//
//  Coordinator.swift
//  MusicStreamingBase
//
//  Created by Куат Оралбеков on 03.12.2025.
//

import XCoordinator
import UIKit

extension Coordinating {
    
    open class Navigation<Route: XCoordinator.Route, Localization>: XCoordinator.NavigationCoordinator<Route>, CoordinatorType {
        
        private let localization: Localization
        public let container: Coordinating.Container
        public var tasks: SynchronizedArray<Task<Void, Error>> = SynchronizedArray()
        
        init(localization: Localization, parent: Container?, root: UINavigationController, initialRoute: Route? = nil) {
            self.localization = localization
            self.container = parent?.child(scope: .container) ?? Container()
            super.init(rootViewController: root, initialRoute: initialRoute)
        }
        
        deinit {
            tasks.drain()
        }
        
    }
    
}
