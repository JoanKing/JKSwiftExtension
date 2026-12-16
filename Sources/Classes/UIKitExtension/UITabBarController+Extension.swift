//
//  UITabBarController+Extension.swift
//  JKSwiftExtension
//
//  Created by IronMan on 2020/12/31.
//

import Foundation
import UIKit

// MARK: - 一、基本的扩展
public extension JKPOP where Base: UITabBarController {
    // MARK: 1.1、当前选择索引
    /// 当前选择索引（找不到 UITabBarController 时返回 nil）
    static var selectedIdx: Int? {
        selectedTabBarController?.selectedIndex
    }

    // MARK: 1.2、当前活跃的 UITabBarController
    /// 当前活跃窗口下、控制器层级中最靠前的 UITabBarController
    /// 会递归查找（含 UINavigationController 导航栈、模态展示、子控制器），避免根控制器不是 TabBarController 时取不到
    static var selectedTabBarController: UITabBarController? {
        guard let root = UIApplication.jk.activeWindow?.rootViewController else { return nil }
        return findTabBarController(in: root)
    }

    /// 在控制器层级中递归查找 UITabBarController
    /// - Parameter controller: 起始控制器
    /// - Returns: 找到的 UITabBarController，找不到返回 nil
    private static func findTabBarController(in controller: UIViewController) -> UITabBarController? {
        if let tabBarController = controller as? UITabBarController {
            return tabBarController
        }
        // 1、优先在模态展示的控制器里找
        if let presented = controller.presentedViewController,
           let tabBarController = findTabBarController(in: presented) {
            return tabBarController
        }
        // 2、再在子控制器里找（含 UINavigationController 的导航栈）
        for child in controller.children {
            if let tabBarController = findTabBarController(in: child) {
                return tabBarController
            }
        }
        return nil
    }

    // MARK: 1.3、用特定数据源刷新tabBar
    /// 用特定数据源刷新 tabBar
    /// - Parameter list: 每个 tab 对应的数据，元素至少 4 项，从后往前依次为：
    ///                   [..., title, 普通图片名, 选中图片名, 保留项]
    /// - Note: list 的元素个数需与 viewControllers 一致；长度不符或元素不足时跳过，不做处理
    func reloadTabarItems(_ list: [[String]]) {
        guard let viewControllers = base.viewControllers,
              viewControllers.count == list.count else { return }
        for (index, controller) in viewControllers.enumerated() {
            let itemList = list[index]
            // 至少需要 4 个元素才能取到 title / 普通图片名 / 选中图片名
            guard itemList.count >= 4 else { continue }
            let title = itemList[itemList.count - 4]
            let image = UIImage(named: itemList[itemList.count - 3])?.withRenderingMode(.alwaysOriginal)
            let selectedImage = UIImage(named: itemList[itemList.count - 2])?.withRenderingMode(.alwaysOriginal)
            controller.tabBarItem = UITabBarItem(title: title, image: image, selectedImage: selectedImage)
        }
    }
}
