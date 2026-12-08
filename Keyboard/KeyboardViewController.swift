import UIKit
import SwiftUI
import Translation

final class KeyboardViewController: UIInputViewController {
    private var host: UIHostingController<KeyboardView>?
    override func viewDidLoad() {
        super.viewDidLoad()
        let root = KeyboardView(insert: { [weak self] text in self?.textDocumentProxy.insertText(text) }, next: { [weak self] in self?.advanceToNextInputMode() })
        let controller = UIHostingController(rootView: root)
        addChild(controller)
        controller.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(controller.view)
        NSLayoutConstraint.activate([
            controller.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            controller.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            controller.view.topAnchor.constraint(equalTo: view.topAnchor),
            controller.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            view.heightAnchor.constraint(equalToConstant: 310)
        ])
        controller.didMove(toParent: self)
        host = controller
    }
}

struct KeyboardView: View {
    let insert: (String) -> Void
    let next: () -> Void
    @State private var draft = ""
    @State private var result = ""
    @State private var status = "Gõ nội dung, chọn ngôn ngữ rồi nhấn Dịch."
    @State private var source = "vi"
    @State private var target = "en"
    @State private var uppercase = false
    @State private var config: TranslationSession.Configuration?
    @State private var pending = ""
    @State private var activeSource = ""
    @State private var activeTarget = ""
    private let languages = [("vi", "VI"), ("en", "EN"), ("fr", "FR"), ("es", "ES"), ("ja", "JA"), ("ko", "KO"), ("zh", "ZH"), ("de", "DE")]
    private let rows = [Array("qwertyuiop"), Array("asdfghjkl"), Array("zxcvbnm")]
    var body: some View {
        VStack(spacing: 5) {
            HStack {
                Picker("Từ", selection: $source) { ForEach(languages, id: \.0) { Text($0.1).tag($0.0) } }
                Button("⇄") { swap(&source, &target) }
                Picker("Sang", selection: $target) { ForEach(languages, id: \.0) { Text($0.1).tag($0.0) } }
                Spacer()
                Button("Dịch") { translate() }.buttonStyle(.borderedProminent).disabled(draft.isEmpty)
                Button("Chèn") { insert(result); draft = ""; result = ""; status = "Đã chèn bản dịch." }.buttonStyle(.bordered).disabled(result.isEmpty)
            }.font(.caption)
            Text(result.isEmpty ? (draft.isEmpty ? status : draft + "\n" + status) : result)
                .font(.system(size: 14)).foregroundStyle(Color.black).lineLimit(2).frame(maxWidth: .infinity, minHeight: 38, alignment: .leading)
                .padding(.horizontal, 8).background(.white, in: RoundedRectangle(cornerRadius: 8))
            ForEach(rows.indices, id: \.self) { row in
                HStack(spacing: 4) {
                    if row == 2 { key("⇧") { uppercase.toggle() } }
                    ForEach(rows[row], id: \.self) { char in
                        let value = uppercase ? String(char).uppercased() : String(char)
                        key(value) { draft += value; result = "" }
                    }
                    if row == 2 { key("⌫") { if !draft.isEmpty { draft.removeLast(); result = "" } } }
                }
            }
            HStack(spacing: 4) {
                key("🌐") { next() }
                key(",") { draft += ","; result = "" }
                key("dấu cách", flexible: true) { draft += " "; result = "" }
                key(".") { draft += "."; result = "" }
                key("Xóa") { draft = ""; result = "" }
            }
        }
        .padding(6).background(Color(red: 0.82, green: 0.85, blue: 0.9))
        .translationTask(config) { session in
            let text = pending
            do {
                let response = try await session.translate(text)
                // Avoid displaying a stale result if the user edited the draft while translating.
                if draft == text { result = response.targetText; status = "Chọn Chèn để đưa bản dịch vào ứng dụng." }
            } catch { status = "Không dịch được. Hãy chuẩn bị ngôn ngữ trong app hoặc thử cặp khác."; result = "" }
        }
    }
    private func key(_ label: String, flexible: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) { Text(label).font(.system(size: label.count > 3 ? 12 : 19)).frame(maxWidth: .infinity).frame(height: 40) }
            .buttonStyle(.plain).foregroundStyle(Color.black).background(.white, in: RoundedRectangle(cornerRadius: 5))
            .frame(maxWidth: flexible ? .infinity : 60)
            .accessibilityLabel(label)
    }
    private func translate() {
        guard source != target else { status = "Chọn hai ngôn ngữ khác nhau."; return }
        pending = draft
        result = ""
        status = "Đang dịch…"
        if config != nil && activeSource == source && activeTarget == target { config?.invalidate() }
        else { activeSource = source; activeTarget = target; config = .init(source: .init(identifier: source), target: .init(identifier: target)) }
    }
}
