//
//  ScreenshotProcessor.swift
//  AIInvoice
//
//  截图处理器 - 从剪贴板读取截图并识别
//

import Foundation
import UIKit
import SwiftData

@Observable
class ScreenshotProcessor {
    var isProcessing = false
    var lastResult: String?
    var lastError: String?

    // 从剪贴板处理截图
    func processScreenshot(modelContext: ModelContext) async {
        // 从剪贴板读取图片
        guard let image = await MainActor.run(body: { UIPasteboard.general.image }) else {
            await MainActor.run {
                lastError = "剪贴板中没有图片"
            }
            return
        }

        await MainActor.run {
            isProcessing = true
            lastError = nil
            lastResult = nil
        }

        defer {
            Task { @MainActor in
                isProcessing = false
            }
        }

        do {
            // 调用AI识别
            let transactionData = try await AIService.shared.analyzeReceipt(image: image)

            // 转换为Transaction
            guard let transaction = transactionData.toTransaction() else {
                await MainActor.run {
                    lastError = "AI识别失败：无法解析账单信息"
                }
                return
            }

            // 保存到数据库
            await MainActor.run {
                modelContext.insert(transaction)
                try? modelContext.save()
                lastResult = "已记录：\(transaction.category) ¥\(String(format: "%.2f", transaction.amount))"

                // 清空剪贴板（防止重复识别）
                UIPasteboard.general.image = nil

                // 3秒后清除提示
                Task {
                    try? await Task.sleep(for: .seconds(3))
                    await MainActor.run {
                        lastResult = nil
                    }
                }
            }

        } catch {
            await MainActor.run {
                lastError = error.localizedDescription

                // 5秒后清除错误提示
                Task {
                    try? await Task.sleep(for: .seconds(5))
                    await MainActor.run {
                        lastError = nil
                    }
                }
            }
        }
    }
}
