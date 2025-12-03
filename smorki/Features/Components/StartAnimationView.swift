//
//  StartAnimationView.swift
//  smorki
//
//  Created by Enzo Enrico on 03/12/25.
//

import SwiftUI

struct StartAnimationView: View {
  @ObservedObject var viewModel: ContentViewModel
  let fontSize: CGFloat

  var body: some View {
    ZStack {
      if viewModel.showStartAnimation {
        // Show opening video or placeholder during animation
        if let lastMessage = viewModel.messageHistory.first,
           let gifData = lastMessage.gifData {
          MessageView(
            message: lastMessage,
            fontSize: fontSize
          )
          .opacity(viewModel.animationOpacity)
        }
      }
    }
  }
}
