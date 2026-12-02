import Testing
@testable import Cirrus

@MainActor
struct SelectMenuTests {
    @Test func selectedOptionFindsMatchingValue() {
        let options = [SelectOption(value: 1, label: "One"), SelectOption(value: 2, label: "Two")]
        #expect(SelectMenu<Int>.selectedOption(in: options, for: 2)?.label == "Two")
    }

    @Test func selectedOptionIsNilForUnknownValue() {
        let options = [SelectOption(value: 1, label: "One")]
        #expect(SelectMenu<Int>.selectedOption(in: options, for: 9) == nil)
    }

    @Test func optionalNilValueIsSelectable() {
        let options: [SelectOption<JobStatus?>] = HistoryTabView.statusFilterOptions
        #expect(SelectMenu<JobStatus?>.selectedOption(in: options, for: nil)?.label == "All statuses")
        #expect(SelectMenu<JobStatus?>.selectedOption(in: options, for: .failed)?.label == "Failed")
    }

    @Test func statusFilterHasDividerAfterAll() {
        let options = HistoryTabView.statusFilterOptions
        #expect(options.first?.value == nil)
        #expect(options[1].dividerBefore)
    }

    @Test func endpointTypeOptionsStartWithLocal() {
        let options = EndpointFormSection.typeOptions(remotes: ["gdrive", "s3"], current: "")
        #expect(options.map(\.label) == ["Local", "gdrive", "s3"])
        #expect(options.first?.value == "")
    }

    @Test func endpointTypeOptionsKeepUnloadedCurrentRemote() {
        let options = EndpointFormSection.typeOptions(remotes: [], current: "dropbox")
        #expect(options.map(\.value) == ["", "dropbox"])
    }

    @Test func endpointTypeOptionsDoNotDuplicateCurrentRemote() {
        let options = EndpointFormSection.typeOptions(remotes: ["gdrive"], current: "gdrive")
        #expect(options.count == 2)
    }
}
