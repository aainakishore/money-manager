import Foundation
import XCTest
@testable import MoneyLensCore

final class MarketResearchTests: XCTestCase {
    func testCatalogAndScenarios() {
        let rows = MarketCatalog.indicators
        XCTAssertEqual(Set(rows.map(\.id)).count, rows.count)
        XCTAssertEqual(rows.count, 23)
        XCTAssertEqual(rows.filter(\.hasFeed).count, 16)
        XCTAssertEqual(MarketMath.importCostChange(oilPercent: 10, fxPercent: 3), 13.3, accuracy: 0.00001)
        XCTAssertEqual(MarketMath.realRate(nominalPercent: 6, inflationPercent: 4), 1.923076923, accuracy: 0.00001)
        XCTAssertEqual(MarketMath.volatilityMove(annualPercent: 18, days: 30), 18 * sqrt(30.0 / 365), accuracy: 0.00001)
    }
    func testYahooPreviousSession() throws {
        let fixture = #"{"chart":{"result":[{"meta":{"regularMarketPrice":110,"regularMarketTime":1733220000,"exchangeTimezoneName":"Asia/Kolkata","chartPreviousClose":50},"timestamp":[1732861800,1733121000,1733207400],"indicators":{"quote":[{"close":[null,100,109]}]}}]}}"#
        let quote = try MarketFeedParser.yahoo(Data(fixture.utf8))
        XCTAssertEqual(quote.history.count, 2)
        XCTAssertEqual(quote.previousValue, 100)
        XCTAssertEqual(quote.changePercent ?? 0, 10, accuracy: 0.00001)
        XCTAssertNotNil(quote.asOf)
    }
    func testMissingQuoteAndTime() throws {
        XCTAssertThrowsError(try MarketFeedParser.yahoo(Data(#"{"chart":{"result":[]}}"#.utf8)))
        let quote = try MarketFeedParser.yahoo(Data(#"{"chart":{"result":[{"meta":{"regularMarketPrice":100}}]}}"#.utf8))
        XCTAssertNil(quote.asOf)
        XCTAssertNil(quote.previousValue)
        XCTAssertNil(quote.changePercent)
    }
    func testCNNReadingAndCache() throws {
        let fixture = #"{"fear_and_greed":{"score":20,"timestamp":"2026-11-28T12:00:00Z","previous_close":25},"fear_and_greed_historical":{"data":[{"x":1795867200000,"y":25},{"x":1795953600000,"y":20}]}}"#
        let quote = try MarketFeedParser.cnn(Data(fixture.utf8))
        XCTAssertEqual(quote.changePoints, -5)
        XCTAssertEqual(quote.history.count, 2)
        var indicator = MarketCatalog.indicators.first { $0.id == "fear_greed" }!
        indicator.observation = quote
        XCTAssertEqual(indicator.reading, "Extreme fear")
        indicator.error = "HTTP 429"
        XCTAssertEqual(indicator.freshness(), "Cached · refresh failed")
    }
}
