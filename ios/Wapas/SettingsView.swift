import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(AppSettings.Keys.baseURL) private var baseURL = AppSettings.defaultBaseURL
    @AppStorage(AppSettings.Keys.mockMode) private var mockMode = true
    @AppStorage(AppSettings.Keys.mockVerdict) private var mockVerdict = "ok"
    @State private var testResult: String?
    @State private var testing = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Mock mode (no backend)", isOn: $mockMode)
                    if mockMode {
                        Picker("Mock verdict", selection: $mockVerdict) {
                            Text("Full refund").tag("ok")
                            Text("IMEI not visible (part refund)").tag("partial")
                            Text("Wrong model (hold)").tag("wrong")
                            Text("Screen photo (hold)").tag("screen")
                        }
                    }
                } footer: {
                    Text("Mock mode answers inside the app with the OTP 4821. Turn it off for the real demo.")
                }

                Section {
                    TextField("http://192.168.1.20:8000", text: $baseURL)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button {
                        Task { await test() }
                    } label: {
                        HStack {
                            Text("Test connection")
                            Spacer()
                            if testing { ProgressView() }
                        }
                    }
                    if let testResult { Text(testResult).font(.footnote) }
                } header: {
                    Text("Backend")
                } footer: {
                    Text("Simulator: http://127.0.0.1:8000. Real iPhone: the laptop's Wi-Fi IP, same network.")
                }

                Section {
                    Button("Reset demo", role: .destructive) {
                        Task { try? await APIClient.shared.resetDemo() }
                    }
                } footer: {
                    Text("Puts the order back to waiting for pickup and the wallet back to ₹0.")
                }

                Section {
                    Text("Wapas is a hackathon prototype built for Paytm Build for India. It is not an official Paytm app. The wallet and money are sandbox.")
                        .font(.footnote)
                        .foregroundStyle(Brand.textSecondary)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }

    private func test() async {
        testing = true
        defer { testing = false }
        do {
            let h = try await APIClient.shared.health()
            testResult = "Connected. AI: \(h.aiProvider)"
        } catch {
            testResult = error.localizedDescription
        }
    }
}
