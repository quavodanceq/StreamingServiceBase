//
//  Tabs.Model.swift
//  MusicStreamingBase
//
//  Created by Куат Оралбеков on 17.12.2025.
//

import XCoordinator

extension Tabs {
    
    enum Tab: Equatable {
        case main
    }
    
    enum Route: XCoordinator.Route {
        case initial
        case tab(_ tab: Tab)
    }
    
    struct Context {
        
    }
    
    struct Localization {
        
    }
    
    enum Segue: SegueType {
        
    }
}
