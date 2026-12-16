//
//  JKTaskManager.swift
//  JKSwiftExtension
//
//  Created by chongwang on 2025/2/5.
//  任务管理器类，用于调度和取消延迟任务。
import Foundation
import Dispatch
// MARK: - 任务管理器类，用于调度和取消延迟任务。
/// 通过 `DispatchWorkItem` 实现任务的延迟执行，并支持任务取消。
public class JKTaskManager {
    
    public init() { }
    
    private struct Entry {
        let item: DispatchWorkItem
        let token: UUID
    }
    
    // 保护 workItems 的访问，使其可以从任意线程安全地调度/取消
    private let lock = NSLock()
    // 存储任务标识符与对应的 DispatchWorkItem 及生成标识
    private var workItems: [String: Entry] = [:]

    /// 调度一个延迟任务。
    /// - Parameters:
    ///   - identifier: 任务的唯一标识符。如果已存在相同标识符的任务，则取消旧任务。
    ///   - delay: 任务的延迟时间（以秒为单位）。
    ///   - task: 需要执行的任务闭包。
    public func scheduleTask(identifier: String, delay: TimeInterval, task: @escaping () -> Void) {
        let token = UUID()
        // 创建一个 DispatchWorkItem，封装任务闭包；执行完成后清理自身，避免字典无限增长
        let workItem = DispatchWorkItem { [weak self] in
            task()
            self?.removeWorkItem(identifier: identifier, token: token)
        }
        
        // 在同一个锁内替换旧任务，避免并发 schedule/cancel 交错导致旧任务被执行或取消丢失
        lock.lock()
        let oldEntry = workItems.updateValue(Entry(item: workItem, token: token), forKey: identifier)
        lock.unlock()
        oldEntry?.item.cancel()
        
        // 在主队列中延迟执行任务
        DispatchQueue.main.asyncAfter(deadline: .now() + max(0, delay), execute: workItem)
    }

    /// 取消指定标识符的任务。
    /// - Parameter identifier: 需要取消的任务的唯一标识符。
    public func cancelTask(identifier: String) {
        lock.lock()
        let entry = workItems.removeValue(forKey: identifier)
        lock.unlock()
        // 取消任务
        entry?.item.cancel()
    }
    
    /// 仅在字典中仍是同一个任务时才移除，避免误删同标识符的新任务
    private func removeWorkItem(identifier: String, token: UUID) {
        lock.lock()
        if workItems[identifier]?.token == token {
            workItems.removeValue(forKey: identifier)
        }
        lock.unlock()
    }
}
