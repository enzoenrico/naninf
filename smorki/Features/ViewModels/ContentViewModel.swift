//
//  ContentViewModel.swift
//  smorki
//
//  Created by Enzo Enrico on 03/12/25.
//

import Combine
import FirebaseAI
import FoundationModels
import SwiftUI

@MainActor
class ContentViewModel: ObservableObject {
	@Published var messageHistory: [Message] = []
	@Published var userInput: String = "> "
	@Published var currentGifData: Message.GifData?
	@Published var showModal: Bool = false
	@Published var showResetModal: Bool = false
	@Published var isGameEnded: Bool = false
	@Published var showStartAnimation: Bool = true
	@Published var animationOpacity: Double = 1.0
	@Published var uiOpacity: Double = 0.0

	let ascii: Ascii
	private var aiManager: AiManager

	init(aiManager: AiManager) {
		self.aiManager = aiManager
		self.ascii = Ascii(targetWidth: 150)
	}

	// MARK: - Game State Management

	func resetAdventure() {
		let endMessage = Message(title: "> Adventure Ended", isLoading: true)
		messageHistory.append(endMessage)

		DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
			self?.messageHistory.removeAll()
			self?.isGameEnded = false
			self?.showStartAnimation = true
			self?.animationOpacity = 1.0
			self?.uiOpacity = 0.0
			self?.initializeGame()
		}
	}

	func initializeGame() {
		if messageHistory.isEmpty {
			startScreen()
		}
	}

	// MARK: - Media Loading

	func loadBundledVideo(prompt: String) async {
		await withCheckedContinuation { continuation in
			Task.detached { [weak self] in
				guard let self = self else {
					continuation.resume()
					return
				}

				var videoURL: URL?
				if let imageAsset = await self.aiManager.generateImage(prompt) {
					print("Image successful")
					if let data = imageAsset.pngData() {
						let tempDir = FileManager.default.temporaryDirectory
						let fileURL = tempDir.appendingPathComponent(UUID().uuidString + ".png")
						try? data.write(to: fileURL)
						videoURL = fileURL
						print(fileURL)
					}
				} else {
					print("No AI video available, using fallback video")
					videoURL = URL(
						string:
							"https://v3.fal.media/files/panda/GlYLge7xLsr9K39M33kG3_output.mp4"
					)!
				}

				guard let finalURL = videoURL else {
					continuation.resume()
					return
				}

				// Load video on background thread
				await self.ascii.loadVideo(url: finalURL)
				await self.ascii.startConversion()

				// Create video data for history using the loaded URL
				let videoData = Message.GifData(
					url: finalURL,
					frameCount: await self.ascii.frameCount,
					aspectRatio: await self.ascii.aspectRatio
				)

				await MainActor.run {
					self.currentGifData = videoData
				}

				continuation.resume()
			}
		}
	}

	func loadBundledGIF(path: String) {
		guard let gifURL = Bundle.main.url(forResource: path, withExtension: "gif") else {
			return
		}

		ascii.loadGIF(from: gifURL)
		ascii.startConversion()

		// Create gif data for history
		let gifData = Message.GifData(
			url: gifURL,
			frameCount: 0,
			aspectRatio: ascii.aspectRatio
		)
		currentGifData = gifData
	}

	// MARK: - Message Submission

	func submitMessage(_ val: String?) async {
		let trimmedInput = val ?? userInput.trimmingCharacters(in: .whitespacesAndNewlines)
		guard trimmedInput != "> " && !trimmedInput.isEmpty else { return }

		// Create loading message immediately on main thread
		let loadingMessage = Message(title: trimmedInput, isLoading: true)
		messageHistory.append(loadingMessage)
		userInput = "> "

		var generatedResult = "No response from model"

		// Generate response from local model
		Task {
			do {
				let response = try await aiManager.chat.sendMessage([
					.init(role: "user", parts: trimmedInput)
				])
				if let response = response.text {
					generatedResult = response

				}
			} catch {
				generatedResult = "No response generated"
			}
		}

		if let imagePrompt = try? await loadVideoQuery(
			generatedResult: generatedResult, trimmedInput: trimmedInput) {
			await loadBundledVideo(prompt: imagePrompt.text!)
		} else {
			print("no image prompt generated")
			return
		}

		let gifDataToUse = currentGifData

		if let index = messageHistory.firstIndex(where: { $0.isLoading }) {
			messageHistory[index] = Message(
				title: trimmedInput,
				response: generatedResult,
				gifData: gifDataToUse
			)
		}

		aiManager.history.append(contentsOf: [
			ModelContent(role: "user", parts: trimmedInput),
			ModelContent(role: "system", parts: generatedResult)
		])

		currentGifData = nil
	}

	func submitMessageSync(_ val: String? = nil) {
		Task {
			showModal = false
			await submitMessage(val)
		}
	}

	// MARK: - Private Helpers

	private func loadVideoQuery(
		generatedResult: String, trimmedInput: String
	) async throws -> GenerateContentResponse {
		let maxResponseLength = 1500

		// First truncate by length, then cut before "What do you do?"
		let lengthTruncatedResult =
			generatedResult.count > maxResponseLength
			? String(generatedResult.prefix(maxResponseLength)) + "..."
			: generatedResult

		// Find and cut before "What do you do?" if it exists
		let finalResult: String
		if let whatDoYouDoRange = lengthTruncatedResult.range(
			of: "What do you do?", options: .caseInsensitive) {
			finalResult = String(lengthTruncatedResult[..<whatDoYouDoRange.lowerBound])
				.trimmingCharacters(in: .whitespacesAndNewlines)
		} else {
			finalResult = lengthTruncatedResult
		}

		let escapedResult =
			finalResult
			.replacingOccurrences(of: "\\", with: "\\\\")
			.replacingOccurrences(of: "\"", with: "\\\"")
			.replacingOccurrences(of: "\n", with: "\\n")
			.replacingOccurrences(of: "\r", with: "\\r")
			.replacingOccurrences(of: "\t", with: "\\t")

		let escapedInput =
			trimmedInput
			.replacingOccurrences(of: "\\", with: "\\\\")
			.replacingOccurrences(of: "\"", with: "\\\"")
			.replacingOccurrences(of: "\n", with: "\\n")
			.replacingOccurrences(of: "\r", with: "\\r")
			.replacingOccurrences(of: "\t", with: "\\t")

		let videoPrompt = try await aiManager.generatorChat.sendMessage([
			.init(
				parts:
					"""
					{
					  "system_response": "\(escapedResult)",
					  "user_input": "\(escapedInput)"
					}
					"""
			)
		])
		return videoPrompt
	}

	private func startScreen() {
		if let opening = Bundle.main.url(forResource: "opening", withExtension: "mp4") {
			let placeholderGifData = Message.GifData(
				url: opening,
				frameCount: 0,
				aspectRatio: 1.0
			)
			let introMessage = Message(
				title: "> Welcome, Mage!",
				response:
					"""
					Breathe, traveler. The way back is sealed.
					There is only the path forward.

					Welcome to the heart of the forgotten. This place you see...
					it is more than mere stone and shadow. It is a living puzzle,
					a labyrinth of secrets designed to guard a prize of immense
					power: the Scroll of Aethelgard.

					Our journey will not be a simple one. The main corridors may
					lead only to ruin and despair. You must look deeper. Examine
					the walls for hidden switches, listen for the echo in hollow
					floors, and understand that the dungeon itself will try to
					deceive you. New paths will reveal themselves only to a keen
					eye and a clever mind.

					Danger lurks in every shadow, but do not let fear master you.
					Your courage is a light as potent as the one from my staff.
					Together, we will navigate its depths, uncover its long-lost
					ways, and claim the power that lies waiting.

					Now... take the first step. Our true journey begins.

					> Type your commands to interact with the world.
					""",
				gifData: placeholderGifData,
			)
			messageHistory.append(introMessage)

			// Start the fade transition after message is added
			DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
				withAnimation(.easeInOut(duration: 1.5)) {
					self?.animationOpacity = 0.0
					self?.uiOpacity = 1.0
				}

				DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
					self?.showStartAnimation = false
				}
			}
		}
	}
}
