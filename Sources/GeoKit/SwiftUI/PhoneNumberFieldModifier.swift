// PhoneNumberFieldModifier.swift
// GeoKit

import SwiftUI

/// Reformats a bound text value as a phone number while the user types.
private struct PhoneNumberFormattingModifier: ViewModifier {
    @Binding var text: String
    let country: Country

    func body(content: Content) -> some View {
        content
            .onChange(of: text) { _, newValue in
                let formatted = PhoneNumberFormatter.formatAsYouType(newValue, country: country)
                if formatted != text {
                    text = formatted
                }
            }
    }
}

/// Same as `PhoneNumberFormattingModifier`, but keeps the caret next to the digit the user just typed
/// instead of letting it jump to the end of the reformatted text.
private struct PhoneNumberCaretPreservingModifier: ViewModifier {
    @Binding var text: String
    @Binding var selection: TextSelection?
    let country: Country

    func body(content: Content) -> some View {
        content
            .onChange(of: text) { _, newValue in
                let formatted = PhoneNumberFormatter.formatAsYouType(newValue, country: country)
                guard formatted != newValue else {
                    return
                }

                let digitsBeforeCaret = digitCountBeforeCaret(in: newValue)
                text = formatted
                if let digitsBeforeCaret {
                    selection = TextSelection(insertionPoint: index(afterDigits: digitsBeforeCaret, in: formatted))
                }
            }
    }

    // MARK: - Caret mapping

    /// Number of digits located before the caret, or `nil` when there is no caret or a range is selected.
    private func digitCountBeforeCaret(in string: String) -> Int? {
        guard case .selection(let range) = selection?.indices, range.isEmpty else {
            return nil
        }
        guard range.lowerBound <= string.endIndex else {
            return nil
        }
        return string[..<range.lowerBound].count(where: \.isNumber)
    }

    /// Index right after the `count`-th digit of `string` (start of the string when `count` is 0).
    private func index(afterDigits count: Int, in string: String) -> String.Index {
        guard count > 0 else {
            return string.startIndex
        }
        var seen = 0
        for index in string.indices where string[index].isNumber {
            seen += 1
            if seen == count {
                return string.index(after: index)
            }
        }
        return string.endIndex
    }
}

public extension View {
    /// Formats `text` as a phone number for `country` as the user types, and keeps the caret next to the
    /// digit being edited when the number is modified in the middle.
    ///
    /// Use it with the `TextField(_:text:selection:)` initializer, passing the same `selection` binding.
    func phoneNumberFormatting(text: Binding<String>,
                               selection: Binding<TextSelection?>,
                               country: Country) -> some View {
        modifier(PhoneNumberCaretPreservingModifier(text: text, selection: selection, country: country))
    }

    /// Formats `text` as a phone number for `country` as the user types, e.g. `"0612345678"` becomes
    /// `"06 12 34 56 78"` for France.
    func phoneNumberFormatting(text: Binding<String>, country: Country) -> some View {
        modifier(PhoneNumberFormattingModifier(text: text, country: country))
    }
}
