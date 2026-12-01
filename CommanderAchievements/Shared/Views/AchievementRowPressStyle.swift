//
//  AchievementRowPressStyle.swift
//  CommanderAchievements
//
//  Created by Jason DeBottis on 11/30/26.
//
import SwiftUI

struct AchievementRowPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
