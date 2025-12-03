//
//  MessageListView.swift
//  smorki
//
//  Created by Enzo Enrico on 03/12/25.
//

import SwiftUI

struct MessageListView: View {
  @ObservedObject var viewModel: ContentViewModel
  let fontSize: CGFloat

  var body: some View {
    ScrollViewReader { proxy in
      ScrollView {
        LazyVStack(alignment: .leading, spacing: 16) {
          ForEach(viewModel.messageHistory, id: \.id) { message in
            MessageView(
              message: message,
              fontSize: fontSize
            )
            .id(message.id)
          }
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .onChange(of: viewModel.messageHistory.count) { _ in
        if let last = viewModel.messageHistory.last {
          withAnimation(.interpolatingSpring) {
            proxy.scrollTo(last.id, anchor: .bottom)
          }
        }
      }
    }
  }
}
