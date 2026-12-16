//
//  DateFormatter+Extension.swift
//  JKSwiftExtension
//
//  Created by IronMan on 2020/10/10.
//

import Foundation

/*
 DateFormatter 创建实例很耗时，如果多次创建 DateFormatter 实例，它可能会减慢app 响应速度，甚至更快地耗尽手机电池的电量。
 */
/// DateFormatter 缓存 key：按 format + locale + timeZone 区分，不同配置不会复用同一个实例
private struct JKDateFormatterKey: Hashable {
    let format: String
    let localeIdentifier: String
    let timeZoneIdentifier: String
}

private final class JKDateFormatterCache: NSObject {
    var formatters: [JKDateFormatterKey: DateFormatter] = [:]
}

private let jkDateFormatterCacheThreadKey = "JKSwiftExtension.jk_dateFormatter.cache"
private let jkDateFormatterCacheLimit = 32

/// 从当前线程缓存中取出指定配置的 DateFormatter；没有则创建并缓存。
/// 缓存按 format/locale/timeZone 隔离，调用方无法拿到实例本身，避免共享可变状态相互污染。
private func jk_dateFormatter(format: String,
                              locale: Locale,
                              timeZone: TimeZone) -> DateFormatter {
    let threadDictionary = Thread.current.threadDictionary
    let cache: JKDateFormatterCache
    if let existing = threadDictionary[jkDateFormatterCacheThreadKey] as? JKDateFormatterCache {
        cache = existing
    } else {
        cache = JKDateFormatterCache()
        threadDictionary[jkDateFormatterCacheThreadKey] = cache
    }
    
    let key = JKDateFormatterKey(format: format,
                                 localeIdentifier: locale.identifier,
                                 timeZoneIdentifier: timeZone.identifier)
    if let formatter = cache.formatters[key] {
        return formatter
    }
    // 防止用户传入大量不同 format 时缓存无限增长
    if cache.formatters.count >= jkDateFormatterCacheLimit {
        cache.formatters.removeAll()
    }
    let formatter = DateFormatter()
    formatter.locale = locale
    formatter.timeZone = timeZone
    formatter.dateFormat = format
    cache.formatters[key] = formatter
    return formatter
}

/// Date -> String（线程安全，format/locale/timeZone 独立缓存，互不影响）
func jk_formatDate(_ date: Date,
                   format: String,
                   locale: Locale,
                   timeZone: TimeZone = .autoupdatingCurrent) -> String {
    return jk_dateFormatter(format: format, locale: locale, timeZone: timeZone).string(from: date)
}

/// String -> Date（线程安全，format/locale/timeZone 独立缓存，互不影响）
func jk_parseDate(_ string: String,
                  format: String,
                  locale: Locale,
                  timeZone: TimeZone = .autoupdatingCurrent) -> Date? {
    return jk_dateFormatter(format: format, locale: locale, timeZone: timeZone).date(from: string)
}

// MARK: - 一、基本扩展
public extension DateFormatter {

    // MARK: 1.1、格式化快捷方式
    /// 格式化快捷方式
    /// - Parameter format: 格式
    convenience init(format: String) {
        self.init()
        dateFormat = format
    }
}
