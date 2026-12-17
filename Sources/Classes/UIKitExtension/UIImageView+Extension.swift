//
//  UIImageView+Extension.swift
//  JKSwiftExtension
//
//  Created by IronMan on 2020/11/16.
//

import UIKit
// MARK: - 一、加载 gif
public extension JKPOP where Base: UIImageView {
    
    // MARK: 1.1、加载本地的gif图片
    /// 加载本地的gif图片
    /// - Parameter name: 图片的名字
    func loadGif(name: String) {
        loadGif(provider: { UIImage.jk.gif(name: name) })
    }
    
    // MARK: 1.2、加载 asset 里面的图片
    /// 加载 asset 里面的图片
    /// - Parameter asset: asset 里面的图片名字
    @available(iOS 9.0, *)
    func loadGif(asset: String) {
        loadGif(provider: { UIImage.jk.gif(asset: asset) })
    }
    
    // MARK: 1.3、加载网络 url 的 gif 图片
    /// 加载网络 url 的 gif 图片
    /// - Parameter url: gif图片的网络地址
    @available(iOS 9.0, *)
    func loadGif(url: String) {
        loadGif(provider: { UIImage.jk.gif(url: url) })
    }
    
    /// 统一的加载入口：通过 token 避免 cell 复用后旧请求覆盖新图片
    private func loadGif(provider: @escaping () -> UIImage?) {
        let token = (objc_getAssociatedObject(base, &jkImageLoadTokenKey) as? Int ?? 0) + 1
        objc_setAssociatedObject(base, &jkImageLoadTokenKey, token, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        DispatchQueue.global().async { [weak base = self.base] in
            let image = provider()
            DispatchQueue.main.async {
                guard let base = base,
                      (objc_getAssociatedObject(base, &jkImageLoadTokenKey) as? Int) == token else { return }
                base.image = image
            }
        }
    }
}

private var jkImageLoadTokenKey: UInt8 = 0
