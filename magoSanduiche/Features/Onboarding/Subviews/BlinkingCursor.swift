//
//  BlinkingCursor.swift
//  magoSanduiche
//
//  Created by Enzo Enrico on 09/12/25.
//

import SwiftUI

struct BlinkingCursor: View {
	var color: Color = .accent

	var body: some View {
		TerminalCursor(color: color)
	}
}
