/// 32 random bytes, two letters or digits for each.
func randomSecret() -> String {
    let digits = Array("0123456789abcdef")
    return String((0..<64).map { _ in digits.randomElement()! })
}

func isRandomSecret(_ text: String) -> Bool {
    text.utf8.count == 64 && text.allSatisfy { "0123456789abcdef".contains($0) }
}
