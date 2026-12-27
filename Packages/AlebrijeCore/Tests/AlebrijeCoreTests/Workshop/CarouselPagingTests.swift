import Testing

@testable import AlebrijeCore

@Suite("Carousel paging")
struct CarouselPagingTests {
    @Test("Arrows move a page and stop with the tray full")
    func arrows() {
        let paging = CarouselPaging(visibleCount: 3, optionCount: 7)
        #expect(paging.lastStart == 4)
        #expect(paging.next(from: 0) == 3)
        #expect(paging.next(from: 3) == 4)
        #expect(paging.next(from: 4) == 4)
        #expect(paging.previous(from: 4) == 1)
        #expect(paging.previous(from: 1) == 0)
        #expect(paging.previous(from: 0) == 0)
    }

    @Test("Arrows are dimmed at the ends")
    func dimmed() {
        let paging = CarouselPaging(visibleCount: 3, optionCount: 7)
        #expect(!paging.canGoBack(from: 0))
        #expect(paging.canGoForward(from: 0))
        #expect(paging.canGoBack(from: 2))
        #expect(paging.canGoForward(from: 2))
        #expect(paging.canGoBack(from: 4))
        #expect(!paging.canGoForward(from: 4))
    }

    @Test(
        "Opening a category shows the selected option's page, kept full",
        arguments: [
            (0, 0), (2, 0), (3, 3), (5, 3), (6, 4),
        ])
    func startShowing(index: Int, start: Int) {
        let paging = CarouselPaging(visibleCount: 3, optionCount: 7)
        #expect(paging.start(showing: index) == start)
        #expect(paging.isVisible(index, from: start))
    }

    @Test("iPad shows 5 at a time")
    func iPad() {
        let paging = CarouselPaging(visibleCount: 5, optionCount: 12)
        #expect(paging.lastStart == 7)
        #expect(paging.start(showing: 6) == 5)
        #expect(paging.start(showing: 11) == 7)
        #expect(paging.next(from: 5) == 7)
    }

    @Test("Fewer options than fit: no arrows, everything visible")
    func fewOptions() {
        let paging = CarouselPaging(visibleCount: 3, optionCount: 2)
        #expect(paging.lastStart == 0)
        #expect(paging.start(showing: 1) == 0)
        #expect(!paging.canGoBack(from: 0))
        #expect(!paging.canGoForward(from: 0))
        #expect(paging.isVisible(0, from: 0) && paging.isVisible(1, from: 0))
        #expect(!paging.isVisible(2, from: 0))
    }

    @Test("No options, odd starts and odd sizes don't break it")
    func edges() {
        let empty = CarouselPaging(visibleCount: 3, optionCount: 0)
        #expect(empty.start(showing: 4) == 0)
        #expect(!empty.canGoForward(from: 0))
        #expect(!empty.isVisible(0, from: 0))

        let paging = CarouselPaging(visibleCount: 0, optionCount: -2)
        #expect(paging.visibleCount == 1 && paging.optionCount == 0)

        let seven = CarouselPaging(visibleCount: 3, optionCount: 7)
        #expect(seven.next(from: -5) == 3)
        #expect(seven.previous(from: 99) == 1)
        #expect(seven.start(showing: -1) == 0)
        #expect(seven.start(showing: 99) == 4)
    }
}
