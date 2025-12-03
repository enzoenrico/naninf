//
//  ContentView.swift
//  smorki
//
//  Created by Enzo Enrico on 30/07/25.
//

import FirebaseAI
import FoundationModels
import SwiftUI

struct ContentView: View {
  @StateObject private var viewModel: ContentViewModel

  init(aiManager: AiManager) {
    _viewModel = StateObject(wrappedValue: ContentViewModel(aiManager: aiManager))
  }

  var body: some View {
    GeometryReader { geometry in
      ZStack {
        // Main app UI
        VStack(spacing: 0) {
          MessageListView(
            viewModel: viewModel,
            fontSize: calculateFontSize(for: geometry.size)
          )

          InputField(
            textContent: $viewModel.userInput,
            onSubmit: { await viewModel.submitMessage(nil) },
            resetAdventure: viewModel.resetAdventure,
            showModal: $viewModel.showModal,
            showResetModal: $viewModel.showResetModal,
            isGameEnded: $viewModel.isGameEnded
          )
          .padding()
        }
        .opacity(viewModel.uiOpacity)

        if viewModel.showModal {
          ActionModal(
            userInput: $viewModel.userInput,
            showModal: $viewModel.showModal,
            submitMessageSync: viewModel.submitMessageSync,
            options: extractOptions(from: viewModel.messageHistory.last?.response ?? "")
          )
          .frame(maxWidth: .infinity, maxHeight: .infinity)
          .background(.black)
          .zIndex(3)
        }

        if viewModel.showResetModal {
          ResetAdventureModal(isPresented: $viewModel.showResetModal) {
            viewModel.resetAdventure()
          }
          .frame(width: .infinity, height: .infinity)
        }
      }
    }
    .onAppear {
      viewModel.initializeGame()
    }
    .enableInjection()
  }

  #if DEBUG
    @ObserveInjection var forceRedraw
  #endif

  private func calculateFontSize(for size: CGSize) -> CGFloat {
    let availableWidth = size.width - 32
    let targetCharacterCount = CGFloat(viewModel.ascii.targetWidth)

    let characterWidthRatio: CGFloat = 0.6
    let calculatedFontSize = availableWidth / (targetCharacterCount * characterWidthRatio)

    return max(min(calculatedFontSize, 20), 4)
  }
}

private func extractOptions(from response: String) -> [String] {
  guard let range = response.range(of: "What do you do?", options: .caseInsensitive) else {
    return []
  }
  let tail = response[range.upperBound...]
  let parsed =
    tail
    .components(separatedBy: .newlines)
    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
    .map { $0.replacingOccurrences(of: #"^>\s*"#, with: "", options: .regularExpression) }
    .filter { !$0.isEmpty }
    .filter {
      $0.range(of: #"^[A-Z]\.\s"#, options: .regularExpression) != nil
    }
  print(parsed)
  return parsed
}
