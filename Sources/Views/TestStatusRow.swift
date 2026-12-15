import SwiftUI

struct TestStatusRow: View {
    let title: String
    @Binding var outcome: TestOutcome
    @ObservedObject var loc: LocalizationManager

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Spacer()
                Text(outcome.label(loc))
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(outcome.color)
            }
            Picker(title, selection: $outcome) {
                ForEach(TestOutcome.allCases) { item in
                    Text(item.label(loc)).tag(item)
                }
            }
            .pickerStyle(SegmentedPickerStyle())
        }
        .padding(.vertical, 4)
    }
}
