//
//  LocalAIModel.swift
//  naninf
//
//  Created by Enzo Enrico on 03/12/25.
//

import FoundationModels

class LocalDungeonMaster: AIModel {
    internal var startingPrompt: String = Prompts.storyPrompt.rawValue

	var session: LanguageModelSession
	var tools: [any Tool]

	init(tools: [any Tool] = []) {
		self.tools = tools
		self.session = LanguageModelSession(
            instructions: Instructions(self.startingPrompt)
		)
		session.prewarm()
	}

	// MARK: - Public functions
	func generate(_ prompt: Prompt) -> AsyncStream<String> {
        AsyncStream { continuation in
            Task.detached { [session] in
                for try await element in session.streamResponse(to: prompt) {
                    continuation.yield(element.content)
                }
                continuation.finish()
            }
        }
	}
}
