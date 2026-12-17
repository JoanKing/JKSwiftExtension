//
//  UIApplication+Extension.swift
//  JKSwiftExtension
//
//  Created by IronMan on 2020/10/9.
//

import UIKit
import CoreLocation

/// 缓存最近一次在主线程获取到的活跃屏幕信息，供非主线程渲染场景使用
private final class JKActiveScreenCache {
    static let shared = JKActiveScreenCache()
    private let lock = NSLock()
    private var screen: UIScreen?
    private var scale: CGFloat = 0
    private var bounds: CGRect = .zero
    
    func update(screen: UIScreen) {
        lock.lock()
        self.screen = screen
        self.scale = screen.scale
        self.bounds = screen.bounds
        lock.unlock()
    }
    
    var cachedScreen: UIScreen? {
        lock.lock()
        defer { lock.unlock() }
        return screen
    }
    
    var cachedScale: CGFloat {
        lock.lock()
        defer { lock.unlock() }
        return scale
    }
    
    var cachedBounds: CGRect {
        lock.lock()
        defer { lock.unlock() }
        return bounds
    }
}

extension UIApplication: JKPOPCompatible {}
// MARK: - 一、基本的扩展
public extension JKPOP where Base: UIApplication {
    //MARK: 1.1、获取当前的keyWindow
    /// 获取当前的keyWindow
    static var keyWindow: UIWindow? {
        return activeWindow
    }
    
    //MARK: 1.1.2、当前活跃窗口所在屏幕
    /// 当前活跃窗口所在的屏幕；非主线程或无窗口时回退到主屏幕
    static var activeScreen: UIScreen {
        if Thread.isMainThread, let screen = activeWindow?.screen {
            JKActiveScreenCache.shared.update(screen: screen)
            return screen
        }
        if let screen = JKActiveScreenCache.shared.cachedScreen {
            return screen
        }
        return UIScreen.main
    }
    
    /// 当前活跃屏幕的缩放比例
    static var activeScreenScale: CGFloat {
        if Thread.isMainThread {
            let scale = activeScreen.scale
            if scale > 0 { return scale }
        }
        let cachedScale = JKActiveScreenCache.shared.cachedScale
        if cachedScale > 0 { return cachedScale }
        let displayScale = UITraitCollection.current.displayScale
        return displayScale > 0 ? displayScale : 1
    }
    
    /// 当前活跃屏幕的 bounds（多屏/分屏场景下比 UIScreen.main 更准确）
    static var activeScreenBounds: CGRect {
        if Thread.isMainThread {
            let bounds = activeScreen.bounds
            if bounds.width > 0, bounds.height > 0 { return bounds }
        }
        let cachedBounds = JKActiveScreenCache.shared.cachedBounds
        if cachedBounds.width > 0, cachedBounds.height > 0 { return cachedBounds }
        return UIScreen.main.bounds
    }
    
    //MARK: 1.1.1、获取当前活跃场景下可用的 window
    /// 获取当前活跃场景下可用的 window(优先 keyWindow)
    ///
    /// 先锁定处于 `foregroundActive` 的 WindowScene，再在该场景内取 keyWindow；
    /// 过滤过严时做防御性降级，尽量不返回 nil。
    /// 多场景(iPad 分屏 / Stage Manager / 折叠屏等)下比跨场景的 `keyWindow` 更准确。
    /// - Note: `safeAreaInsets` 等属性请在主线程访问
    static var activeWindow: UIWindow? {
        if #available(iOS 13.0, *) {
            let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            let activeScene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
            guard let scene = activeScene else { return nil }
            // 1. 优先 normal 层级的正常窗口中的 keyWindow
            let candidateWindows = scene.windows.filter { !$0.isHidden && $0.windowLevel == .normal }
            // 2. 防御性降级：过滤过严时放宽到该场景内任意 keyWindow / 任意 window
            return candidateWindows.first { $0.isKeyWindow }
                ?? candidateWindows.first
                ?? scene.windows.first { $0.isKeyWindow }
                ?? scene.windows.first
        } else {
            return UIApplication.shared.keyWindow
        }
    }
    
    // MARK: 1.2、获取屏幕的方向
    /// 获取屏幕的方向
    static var screenOrientation: UIInterfaceOrientation {
        if #available(iOS 13, *) {
            return UIApplication.jk.activeWindow?.windowScene?.interfaceOrientation ?? .unknown
        } else {
            return UIApplication.shared.statusBarOrientation
        }
    }
    
    // MARK: 1.3、获取根控制器
    /// 获取根控制器
    /// - Parameter base: 哪个控制器为基准
    /// - Returns: 返回 UIViewController
    static func topViewController(_ base: UIViewController? = UIApplication.jk.activeWindow?.rootViewController) -> UIViewController? {
        if let nav = base as? UINavigationController {
            return topViewController(nav.visibleViewController)
        }
        if let tab = base as? UITabBarController {
            if let selected = tab.selectedViewController {
                return topViewController(selected)
            }
        }
        if let presented = base?.presentedViewController {
            return topViewController(presented)
        }
        return base
    }
    
    // MARK: 1.4、设备信息的获取
    /// 设备信息的获取
    static var userAgent: String {
        if let info = Bundle.main.infoDictionary {
            let executable = info[kCFBundleExecutableKey as String] as? String ?? "Unknown"
            let bundle = info[kCFBundleIdentifierKey as String] as? String ?? "Unknown"
            let version = info[kCFBundleVersionKey as String] as? String ?? "Unknown"
            let osNameVersion: String = {
                let versionString: String
                if #available(OSX 10.10, *) {
                    let version = ProcessInfo.processInfo.operatingSystemVersion
                    versionString = "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
                } else {
                    versionString = "10.9"
                }
                return "iOS \(versionString)"
            }()
            return "\(executable)/\(bundle) (\(version); \(osNameVersion))"
        }
        return "JK" + Bundle.jk.appVersion
    }
    
    // MARK: 1.5、app定位区域
    /// app定位区域
    static var localizations: String? {
        // CFBundleLocalizations 在 Info.plist 中是数组，原来按 String 取值永远为 nil
        guard let weakInfoDictionary = Bundle.jk.infoDictionary,
              let localizations = weakInfoDictionary[String(kCFBundleLocalizationsKey)] as? [String],
              !localizations.isEmpty else {
            return nil
        }
        return localizations.joined(separator: ",")
    }
    
    // MARK: 1.6、检查用户是否打开系统推送权限
    /// 检查用户是否打开系统推送权限
    // 判断用户是否允许推送
    static func checkPushNotification(completion: @escaping (_ authorized: Bool) -> ()) {
        if #available(iOS 10.0, *) {
            UNUserNotificationCenter.current().getNotificationSettings { (settings) in
                let authorized = settings.authorizationStatus == .authorized
                // 回调统一回到主线程，方便调用方更新 UI
                DispatchQueue.main.async {
                    completion(authorized)
                }
            }
        } else {
            let _autorized = UIApplication.shared.currentUserNotificationSettings?.types.contains(.alert) ?? false
            completion(_autorized)
        }
    }
    
    // MARK: 1.7、注册APNs远程推送
    /// 注册APNs远程推送
    static func registerAPNsWithDelegate(_ delegate: Any) {
        if #available(iOS 10.0, *) {
            let options: UNAuthorizationOptions = [.alert, .badge, .sound]
            let center = UNUserNotificationCenter.current()
            // 类型不符时不再强转崩溃，直接忽略设置 delegate
            if let delegate = delegate as? UNUserNotificationCenterDelegate {
                center.delegate = delegate
            }
            center.requestAuthorization(options: options){ (granted: Bool, error:Error?) in
                if granted {
                    print("success")
                }
            }
            UIApplication.shared.registerForRemoteNotifications()
            //            center.delegate = self
        } else {
            // 请求授权
            let types: UIUserNotificationType = [.alert, .badge, .sound]
            let settings = UIUserNotificationSettings(types: types, categories: nil)
            UIApplication.shared.registerUserNotificationSettings(settings)
            // 需要通过设备UDID, 和app bundle id, 发送请求, 获取deviceToken
            UIApplication.shared.registerForRemoteNotifications()
        }
    }
    
    @available(iOS 10.0, *)
    func addLocalUserNoti(trigger: AnyObject,
                          content: UNMutableNotificationContent,
                       identifier: String,
                   notiCategories: AnyObject,
                          repeats: Bool = true,
                          handler: ((UNUserNotificationCenter, UNNotificationRequest, NSError?)->Void)?) {
        
        var notiTrigger: UNNotificationTrigger?
        if let date = trigger as? NSDate {
            var interval = date.timeIntervalSince1970 - NSDate().timeIntervalSince1970
            interval = interval < 0 ? 1 : interval
            // 重复通知的间隔必须 >= 60 秒，否则 UNTimeIntervalNotificationTrigger 会抛异常
            let triggerRepeats = repeats && interval >= 60
            notiTrigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: triggerRepeats)
        } else if let components = trigger as? DateComponents {
            notiTrigger = UNCalendarNotificationTrigger(dateMatching: components as DateComponents, repeats: repeats)
        } else if let region = trigger as? CLCircularRegion {
            notiTrigger = UNLocationNotificationTrigger(region: region, repeats: repeats)
        }
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: notiTrigger)
        let center = UNUserNotificationCenter.current()
        
        center.add(request) { (error) in
            if let error = error {
                JKPrint("推送添加失败：\(error.localizedDescription)")
            } else {
                JKPrint("推送已添加成功")
            }
            handler?(center, request, error as NSError?)
        }
    }
    
    // MARK: 1.8、app商店链接
    /// app商店链接
    @discardableResult
    static func appSroreUrlWithID(_ appleID: String) -> String {
        return "itms-apps://itunes.apple.com/app/id\(appleID)?mt=8"
    }
    
    // MARK: 1.09、打开app商店链接
    /// app商店链接
    static func openAppSroreUrlWithID(_ appleID: String)  {
        let appStoreUrl = appSroreUrlWithID(appleID)
        openThirdPartyApp(thirdPartyAppDeeplink: appStoreUrl) { _ in
        }
    }
    
    // MARK: 1.10、app详情链接
    /// app详情链接
    @discardableResult
    static func appDetailUrlWithID(_ appleID: String) -> String {
        let detailUrl = "http://itunes.apple.com/cn/lookup?id=\(appleID)"
        return detailUrl
    }
    
    // MARK: 1.11、评分App链接
    /// 评分App链接
    @discardableResult
    static func rateAppUrlWithID(_ appleID: String) -> String {
        return "itms-apps://itunes.apple.com/app/id\(appleID)?action=write-review"
    }
    
    // MARK: 1.12、打开评分App界面
    /// 打开评分App链接
    static func openRateAppUrlWithID(_ appleID: String) {
        let rateAppUrl = rateAppUrlWithID(appleID)
        openThirdPartyApp(thirdPartyAppDeeplink: rateAppUrl) { _ in
        }
    }
    
    //MARK: 1.13、设置APP是否常亮
    /// 设置APP是否常亮
    static func isIdleTimerDisabled(isIdleTimerDisabled: Bool) {
        UIApplication.shared.isIdleTimerDisabled = isIdleTimerDisabled
    }
    
    //MARK: 1.14、APP主动崩溃
    /// APP主动崩溃
    static func exitApp() {
        // 默认的程序结束函数
        abort()
    }
}

// MARK: - 二、打开系统应用和第三方APP
/// 系统app
public enum JKSystemAppType: String {
    case safari = "http://"
    case googleMaps = "http://maps.google.com"
    case Phone = "tel://"
    case SMS = "sms://"
    case Mail = "mailto://"
    case iBooks = "ibooks://"
    case AppStore = "itms-apps://itunes.apple.com"
    case Music = "music://"
    case Videos = "videos://"
}

public extension JKPOP where Base: UIApplication {
    // MARK: 2.1、打开系统app
    /// 打开系统app
    /// - Parameter type: 系统app类型
    static func openSystemApp(type: JKSystemAppType, complete: @escaping ((Bool) -> Void)) {
        JKGlobalTools.openUrl(url: URL(string: type.rawValue)!, complete: complete)
    }
    
    // MARK: 2.2、打开第三方app
    /// 打开第三方app
    /// - Parameter thirdPartyAppDeeplink: 第三方app的Deeplink
    static func openThirdPartyApp(thirdPartyAppDeeplink: String, complete: @escaping ((Bool) -> Void)) {
        guard let url = URL(string: thirdPartyAppDeeplink) else {
            complete(false)
            return
        }
        JKGlobalTools.openUrl(url: url, complete: complete)
    }
}
