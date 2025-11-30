//
//  Coordinator.swift
//  MusicStreamingBase
//
//  Created by Куат Оралбеков on 28.11.2025.
//

import XCoordinator

public enum Coordinating { }

public protocol CoordinatorType: XCoordinator.Coordinator where Self: AnyObject {
    
    associatedtype Localization
    typealias Container = Coordinating.Container
    
}
