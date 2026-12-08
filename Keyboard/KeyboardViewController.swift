import UIKit
import SwiftUI
import Translation
import NaturalLanguage

final class KeyboardViewController: UIInputViewController {
    private var host: UIHostingController<KeyboardView>?
    override func viewDidLoad() {
        super.viewDidLoad()
        let root = KeyboardView(
            insert: { [weak self] text in self?.textDocumentProxy.insertText(text) },
            next: { [weak self] in self?.advanceToNextInputMode() },
            hideKeyboard: { [weak self] in self?.dismissKeyboard() }
        )
        let controller = UIHostingController(rootView: root)
        addChild(controller)
        controller.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(controller.view)
        NSLayoutConstraint.activate([
            controller.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            controller.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            controller.view.topAnchor.constraint(equalTo: view.topAnchor),
            controller.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            view.heightAnchor.constraint(equalToConstant: 340)
        ])
        controller.didMove(toParent: self)
        host = controller
    }
}

struct KeyboardView: View {
    let insert: (String) -> Void
    let next: () -> Void
    let hideKeyboard: () -> Void
    @Environment(\.colorScheme) private var colorScheme
    @State private var draft = ""
    @State private var result = ""
    @State private var status = "Gõ nội dung, chọn ngôn ngữ rồi nhấn Dịch."
    @State private var source = "vi"
    @State private var target = "en"
    @State private var autoDetect = true
    // Mặc định Online để không cần tải ngôn ngữ Apple trong bàn phím.
    @State private var online = true
    @State private var uppercase = false
    @State private var config: TranslationSession.Configuration?
    @State private var pending = ""
    @State private var activeSource = ""
    @State private var activeTarget = ""
    @State private var isWorking = false
    // 32 ngôn ngữ giống app chính; bàn phím dùng nhãn ngắn (mã) cho gọn.
    private let languages = [
        ("ar", "AR"), ("bn", "BN"), ("bg", "BG"), ("zh-CN", "ZH-CN"), ("zh-TW", "ZH-TW"),
        ("cs", "CS"), ("da", "DA"), ("nl", "NL"), ("en", "EN"), ("fi", "FI"),
        ("fr", "FR"), ("de", "DE"), ("el", "EL"), ("hi", "HI"), ("hu", "HU"),
        ("id", "ID"), ("it", "IT"), ("ja", "JA"), ("ko", "KO"), ("ms", "MS"),
        ("no", "NO"), ("pl", "PL"), ("pt", "PT"), ("ro", "RO"), ("ru", "RU"),
        ("sk", "SK"), ("es", "ES"), ("sv", "SV"), ("th", "TH"), ("tr", "TR"),
        ("uk", "UK"), ("vi", "VI")
    ]
    private let rows = [Array("qwertyuiop"), Array("asdfghjkl"), Array("zxcvbnm")]

    // Màu giống bàn phím hệ thống iOS: nền xám/đen, phím trắng/xám đậm, bo tròn.
    private var keyboardBackground: Color {
        colorScheme == .dark ? Color.black : Color(red: 0.82, green: 0.84, blue: 0.87)
    }
    private var keyBackground: Color {
        colorScheme == .dark ? Color(red: 0.23, green: 0.23, blue: 0.24) : Color.white
    }
    private var keyForeground: Color {
        colorScheme == .dark ? Color.white : Color.black
    }

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 6) {
                Picker("Từ", selection: $source) { ForEach(languages, id: \.0) { Text($0.1).tag($0.0) } }
                    .pickerStyle(.menu).font(.caption).disabled(isWorking)
                Button("⇄") { swap(&source, &target); autoDetect = false; status = "Đã đổi chiều dịch." }
                    .font(.caption).disabled(isWorking)
                Picker("Sang", selection: $target) { ForEach(languages, id: \.0) { Text($0.1).tag($0.0) } }
                    .pickerStyle(.menu).font(.caption).disabled(isWorking)
                Spacer()
                Button("Dịch") { translate() }.buttonStyle(.borderedProminent).controlSize(.small).disabled(isWorking || draft.isEmpty)
                Button("Chèn") { insert(result); draft = ""; result = ""; status = "Đã chèn bản dịch." }.buttonStyle(.bordered).controlSize(.small).disabled(result.isEmpty)
            }
            HStack(spacing: 6) {
                pillButton(autoDetect ? "Tự ND ✓" : "Tự ND", active: autoDetect) { autoDetect.toggle() }.disabled(isWorking)
                pillButton(online ? "Online ✓" : "Online", active: online) { online.toggle() }.disabled(isWorking)
                Spacer()
                Button { UIPasteboard.general.string = result; status = "Đã sao chép bản dịch." } label: { Label("Sao chép", systemImage: "doc.on.doc") }
                    .font(.caption2).buttonStyle(.bordered).controlSize(.small).disabled(result.isEmpty)
                Button { hideKeyboard() } label: { Label("Ẩn", systemImage: "keyboard.chevron.compact.down") }
                    .font(.caption2).buttonStyle(.bordered).controlSize(.small)
            }
            if online {
                Text("Online cần Full Access (Cài đặt → Bàn phím → Allow Full Access).").font(.caption2).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
            }
            Text(result.isEmpty ? (draft.isEmpty ? status : draft + "\n" + status) : result)
                .font(.system(size: 14)).foregroundStyle(keyForeground).lineLimit(2).frame(maxWidth: .infinity, minHeight: 36, alignment: .leading)
                .padding(.horizontal, 8).background(keyBackground, in: RoundedRectangle(cornerRadius: 8))
            ForEach(rows.indices, id: \.self) { row in
                HStack(spacing: 6) {
                    if row == 2 { key("⇧") { uppercase.toggle() } }
                    ForEach(rows[row], id: \.self) { char in
                        let value = uppercase ? String(char).uppercased() : String(char)
                        key(value) { appendDraft(value) }
                    }
                    if row == 2 { key("⌫") { deleteLast() } }
                }
            }
            HStack(spacing: 6) {
                key("🌐") { next() }
                key(",") { appendDraft(",") }
                key("dấu cách", flexible: true) { appendDraft(" ") }
                key(".") { appendDraft(".") }
                key("Xóa") { draft = ""; result = "" }
            }
        }
        .padding(6).background(keyboardBackground)
        .translationTask(config) { session in
            let text = pending
            do {
                let response = try await session.translate(text)
                // Dịch xong: xoá chữ gốc, chỉ giữ bản dịch.
                if draft == text { result = response.targetText; draft = ""; status = "Đã dịch. Nhấn Chèn để chèn vào app." }
                isWorking = false
            } catch {
                // Ngoại tuyến lỗi (chưa tải ngôn ngữ / cặp không hỗ trợ) → tự thử online.
                if draft == text {
                    status = "Ngoại tuyến lỗi, đang thử online…"
                    await translateOnline(text: text, from: activeSource, to: activeTarget, isFallback: true)
                } else {
                    status = "Không dịch được. Hãy nhấn Dịch lại."
                    result = ""
                    isWorking = false
                }
            }
        }
    }

    private func appendDraft(_ s: String) {
        // Gõ tiếp sau khi đã dịch: nối vào bản dịch, không quay lại chữ gốc.
        if !result.isEmpty { draft = result + s; result = "" }
        else { draft += s }
    }

    private func deleteLast() {
        if !result.isEmpty { result.removeLast() }
        else if !draft.isEmpty { draft.removeLast() }
    }

    private func pillButton(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) { Text(title).font(.caption2).padding(.horizontal, 8).padding(.vertical, 4) }
            .background(active ? Color.blue : keyBackground, in: Capsule())
            .foregroundStyle(active ? Color.white : keyForeground)
    }

    private func key(_ label: String, flexible: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) { Text(label).font(.system(size: label.count > 3 ? 14 : 22)).frame(maxWidth: .infinity).frame(height: 44) }
            .buttonStyle(.plain).foregroundStyle(keyForeground).background(keyBackground, in: RoundedRectangle(cornerRadius: 6))
            .shadow(color: colorScheme == .dark ? .clear : .black.opacity(0.15), radius: 0, y: 1)
            .frame(maxWidth: flexible ? .infinity : 60)
            .accessibilityLabel(label)
    }

    private func translate() {
        if autoDetect {
            guard let detected = detectedLanguage(draft) else { status = "Không nhận diện được ngôn ngữ; hãy nhập thêm chữ hoặc tắt Tự ND và chọn thủ công."; return }
            source = detected
        }
        guard source != target else { status = "Chọn hai ngôn ngữ khác nhau."; return }
        if online {
            let text = draft, from = source, to = target
            Task { await translateOnline(text: text, from: from, to: to, isFallback: false) }
            return
        }
        pending = draft
        result = ""
        status = "Đang dịch…"
        isWorking = true
        if config != nil && activeSource == source && activeTarget == target { config?.invalidate() }
        else { activeSource = source; activeTarget = target; config = .init(source: .init(identifier: source), target: .init(identifier: target)) }
    }

    private func detectedLanguage(_ text: String) -> String? {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        guard let code = recognizer.dominantLanguage?.rawValue else { return nil }
        // Natural Language có thể báo script thay vì vùng cho tiếng Trung.
        let normalized: String
        if code == "zh-Hans" || code == "zh" { normalized = "zh-CN" }
        else if code == "zh-Hant" { normalized = "zh-TW" }
        else { normalized = code }
        return languages.contains(where: { $0.0 == normalized }) ? normalized : nil
    }

    @MainActor private func translateOnline(text: String, from: String, to: String, isFallback: Bool) async {
        guard text.utf8.count <= 500 else {
            status = "MyMemory chỉ nhận tối đa 500 byte mỗi lần. Hãy chia nhỏ văn bản."
            isWorking = false
            return
        }
        isWorking = true
        result = ""
        status = isFallback ? "Ngoại tuyến lỗi, đang thử online…" : "Đang gửi văn bản đến MyMemory…"
        var components = URLComponents(string: "https://api.mymemory.translated.net/get")!
        components.queryItems = [URLQueryItem(name: "q", value: text), URLQueryItem(name: "langpair", value: "\(from)|\(to)")]
        guard let url = components.url else {
            status = "Không tạo được yêu cầu dịch."
            isWorking = false
            return
        }
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else { throw KeyboardOnlineError.server }
            let parsed = try JSONDecoder().decode(KeyboardMyMemoryResponse.self, from: data)
            guard parsed.responseStatus == 200, let translated = parsed.responseData?.translatedText, !translated.isEmpty else {
                if draft == text {
                    status = "Không thể dịch: " + (parsed.responseDetails ?? "Dịch vụ không hỗ trợ hoặc hết hạn mức.")
                } else {
                    status = "Đã sửa bản nháp, hãy nhấn Dịch lại."
                }
                isWorking = false
                return
            }
            if draft == text {
                // Dịch xong: xoá chữ gốc, chỉ giữ bản dịch.
                result = translated
                draft = ""
                status = isFallback ? "Ngoại tuyến lỗi, đã dịch online. Nhấn Chèn để chèn vào app." : "Đã dịch online. Nhấn Chèn để chèn vào app."
            } else {
                status = "Đã sửa bản nháp, hãy nhấn Dịch lại."
            }
        } catch {
            if draft == text {
                status = isFallback
                    ? "Cả ngoại tuyến và online đều lỗi. Mở app Dịch Bàn Phím để tải ngôn ngữ trước, hoặc bật Full Access cho Online."
                    : "Không thể kết nối hoặc đọc kết quả dịch: \(error.localizedDescription)"
            } else {
                status = "Đã sửa bản nháp, hãy nhấn Dịch lại."
            }
        }
        isWorking = false
    }
}

private struct KeyboardMyMemoryResponse: Decodable {
    struct Data: Decodable { let translatedText: String? }
    let responseData: Data?
    let responseStatus: Int?
    let responseDetails: String?
}
private enum KeyboardOnlineError: Error { case server }
