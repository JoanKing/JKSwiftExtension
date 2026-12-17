//
//  UIScreen+Extension.swift
//  JKSwiftExtension
//
//  Created by IronMan on 2020/10/10.
//

import UIKit
extension UIScreen: JKPOPCompatible {}
// MARK: - 一、基本的扩展
public extension JKPOP where Base: UIScreen {

    // MARK: 1.1、获取宽度
    /// 获取宽度
    static var width: CGFloat {
        return UIApplication.jk.activeScreen.bounds.size.width
    }

    // MARK: 1.2、获取高度
    /// 获取宽度
    static var height: CGFloat {
        return UIApplication.jk.activeScreen.bounds.size.height
    }

    // MARK: 1.3、截屏或者录屏通知
    /// 截屏或者录屏通知
    /// - Parameter action: 事件
    @discardableResult
    static func detectScreenShot(_ action: @escaping (String) -> Void) -> [NSObjectProtocol] {
        let mainQueue = OperationQueue.main
        var observers: [NSObjectProtocol] = []
        let screenshotObserver = NotificationCenter.default.addObserver(forName: UIApplication.userDidTakeScreenshotNotification, object: nil, queue: mainQueue) { _ in
            action("截屏")
        }
        observers.append(screenshotObserver)
        //监听录屏通知,iOS 11后才有录屏
        if #available(iOS 11.0, *) {
            //如果正在捕获此屏幕（例如，录制、空中播放、镜像等），则为真
            if UIApplication.jk.activeScreen.isCaptured {
                action("录屏")
            }
            //捕获的屏幕状态发生变化时,会发送UIScreenCapturedDidChange通知,监听该通知
            let capturedObserver = NotificationCenter.default.addObserver(forName: UIScreen.capturedDidChangeNotification, object: nil, queue: mainQueue) { _ in
                // 通知在开始和结束录屏时都会触发，需要根据当前状态区分
                action(UIApplication.jk.activeScreen.isCaptured ? "录屏" : "结束录屏")
            }
            observers.append(capturedObserver)
        }
        return observers
    }
    
    // MARK: 1.4、获取屏幕对角线长度
    /// 1.4、获取屏幕对角线长度
     static var diagonalLength: CGFloat {
        let size = UIApplication.jk.activeScreen.bounds.size
        return sqrt(pow(size.width, 2) + pow(size.height, 2))
    }
}

