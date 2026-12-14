//
//  CloudKitServiceTests.TypedListResponses.swift
//  MistKit
//
//  Created by Leo Dion.
//  Copyright © 2026 BrightDigit.
//
//  Permission is hereby granted, free of charge, to any person
//  obtaining a copy of this software and associated documentation
//  files (the "Software"), to deal in the Software without
//  restriction, including without limitation the rights to use,
//  copy, modify, merge, publish, distribute, sublicense, and/or
//  sell copies of the Software, and to permit persons to whom the
//  Software is furnished to do so, subject to the following
//  conditions:
//
//  The above copyright notice and this permission notice shall be
//  included in all copies or substantial portions of the Software.
//
//  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
//  EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES
//  OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
//  NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT
//  HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY,
//  WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
//  FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR
//  OTHER DEALINGS IN THE SOFTWARE.
//

internal import Foundation
internal import Testing

@testable import MistKit

extension CloudKitServiceTests {
  /// Regression coverage for `brightdigit/MistKit#509`: `records/modify` and
  /// `records/query` responses carrying typed `*_LIST` tags (`STRING_LIST`,
  /// `INT64_LIST`, `REFERENCE_LIST`, etc.) must decode end-to-end.
  @Suite("Typed List Responses", .enabled(if: Platform.isCryptoAvailable))
  internal struct TypedListResponses {
    private static func makeService(
      responsesByOperation: [String: ResponseConfig]
    ) throws -> CloudKitService {
      let provider = ResponseProvider(responses: responsesByOperation)
      let transport = MockTransport(responseProvider: provider)
      return try CloudKitService(
        containerIdentifier: TestConstants.serviceContainerIdentifier,
        credentials: Credentials(apiAuth: APICredentials(apiToken: TestConstants.apiToken)),
        transport: transport
      )
    }

    @Test("modifyRecords decodes STRING_LIST and INT64_LIST response fields")
    internal func modifyRecordsDecodesTypedListFields() async throws {
      guard #available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *) else {
        Issue.record("CloudKitService is not available on this operating system.")
        return
      }
      let json = """
        {
          "records": [
            {
              "recordName": "sim-runtime-1",
              "recordType": "SimulatorRuntime",
              "recordChangeTag": "tag-1",
              "fields": {
                "sdkBuildNumbers": {
                  "value": ["22A3351", "22B81"],
                  "type": "STRING_LIST"
                },
                "supportedArchs": {
                  "value": [1, 2],
                  "type": "INT64_LIST"
                }
              }
            }
          ]
        }
        """
      let response = ResponseConfig.success(body: Data(json.utf8))
      let service = try Self.makeService(responsesByOperation: ["modifyRecords": response])

      let operation = RecordOperation.create(
        recordType: "SimulatorRuntime",
        recordName: "sim-runtime-1",
        fields: [
          "sdkBuildNumbers": .string(.list(["22A3351", "22B81"])),
          "supportedArchs": .int64(.list([1, 2])),
        ]
      )
      let results = try await service.modifyRecords(
        [operation],
        database: .public(.prefers(.serverToServer))
      )

      let records = results.records
      #expect(records.count == 1)
      let record = try #require(records.first)
      #expect(record.recordName == "sim-runtime-1")
      #expect(record.fields["sdkBuildNumbers"] == .string(.list(["22A3351", "22B81"])))
      #expect(record.fields["supportedArchs"] == .int64(.list([1, 2])))
    }

    @Test("queryRecords decodes STRING_LIST and REFERENCE_LIST response fields")
    internal func queryRecordsDecodesTypedListFields() async throws {
      guard #available(macOS 11.0, iOS 14.0, tvOS 14.0, watchOS 7.0, *) else {
        Issue.record("CloudKitService is not available on this operating system.")
        return
      }
      let json = """
        {
          "records": [
            {
              "recordName": "sim-runtime-1",
              "recordType": "SimulatorRuntime",
              "recordChangeTag": "tag-1",
              "fields": {
                "sdkBuildNumbers": {
                  "value": ["22A3351", "22B81"],
                  "type": "STRING_LIST"
                },
                "relatedReleases": {
                  "value": [
                    {
                      "recordName": "rel-1",
                      "action": "NONE"
                    }
                  ],
                  "type": "REFERENCE_LIST"
                }
              }
            }
          ]
        }
        """
      let response = ResponseConfig.success(body: Data(json.utf8))
      let service = try Self.makeService(responsesByOperation: ["queryRecords": response])

      let result: QueryResult = try await service.queryRecords(
        MistKit.Query(recordType: "SimulatorRuntime"),
        database: .public(.prefers(.serverToServer))
      )

      #expect(result.records.count == 1)
      let record = try #require(result.records.first)
      #expect(record.fields["sdkBuildNumbers"] == .string(.list(["22A3351", "22B81"])))
      #expect(
        record.fields["relatedReleases"]
          == .reference(.list([Reference(recordName: "rel-1", action: Reference.Action.none)]))
      )
    }
  }
}
