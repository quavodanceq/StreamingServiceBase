//
//  Tabs.Coordinator.swift
//  MusicStreamingBase
//
//  Created by Куат Оралбеков on 17.12.2025.
//

import XCoordinator

extension Tabs {
    
    final class Coordinator: XCoordinator.TabBarCoordinator<Tabs.Route>, CoordinatorType {
        
        typealias Localization = Tabs.Localization
        
        var container: CoordinatorType.Container
        
        var tasks: SynchronizedArray<Task<Void, any Error>> = .init()
        
        private let main: Main.Builder
        
        private var tabs: [Tabs.Tab: Presentable] = [:]
        
        init(parent: CoordinatorType.Container?) {
            
            self.container = parent?.child(scope: .container) ?? CoordinatorType.Container()
            
            self.main = Main.Builder(parent: container)
            
            let root = Tabs.TabBarController()
            super.init(rootViewController: root, initialRoute: .initial)
            let mainCoordinator = main.make(context: .init())
            tabs[.main] = mainCoordinator
            root.viewControllers = [mainCoordinator.rootViewController]
            root.selectedViewController = mainCoordinator.rootViewController
            
        }
        
        override func prepareTransition(for route: Tabs.Route) -> TabBarTransition {
            switch route {
            case .initial:
                return .none()
            case .tab(let tab):
                switch tab {
                case .main:
                    guard let presentable = tabs[.main] else { return .none() }
                    return .select(presentable)
                }
            }
        }
        
    }
    
}
