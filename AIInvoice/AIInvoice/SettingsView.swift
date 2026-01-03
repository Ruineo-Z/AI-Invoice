//
//  SettingsView.swift
//  AIInvoice
//
//  设置页面 - 配置智谱API Key
//

import SwiftUI

struct SettingsView: View {
    @State private var apiKey: String = ""
    @State private var showingSaved = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("为了使用AI截图识别功能，需要配置智谱API Key")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("AI识别设置")
                }

                Section {
                    SecureField("API Key", text: $apiKey)
                        .textContentType(.password)
                        .autocorrectionDisabled()

                    Link("获取API Key", destination: URL(string: "https://open.bigmodel.cn/usercenter/apikeys")!)
                        .font(.caption)
                } header: {
                    Text("智谱API Key")
                } footer: {
                    Text("使用GLM-4.5V模型识别截图\nAPI Key仅保存在本地，不会上传")
                }

                Section {
                    Button("保存") {
                        saveAPIKey()
                    }
                    .disabled(apiKey.isEmpty)
                }
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") {
                        dismiss()
                    }
                }
            }
            .alert("已保存", isPresented: $showingSaved) {
                Button("确定", role: .cancel) {
                    dismiss()
                }
            }
            .onAppear {
                loadAPIKey()
            }
        }
    }

    private func loadAPIKey() {
        if let saved = UserDefaults(suiteName: "group.com.ruinow.AIInvoice")?.string(forKey: "zhipu_api_key") {
            apiKey = saved
        }
    }

    private func saveAPIKey() {
        UserDefaults(suiteName: "group.com.ruinow.AIInvoice")?.set(apiKey, forKey: "zhipu_api_key")
        showingSaved = true
    }
}

#Preview {
    SettingsView()
}
