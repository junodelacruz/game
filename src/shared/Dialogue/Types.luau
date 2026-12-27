--!strict
-- Shapes of the NPC dialogue data and state. Types only, no logic.

export type Line = {
	text: string,
}

export type Conversation = {
	lines: { Line },
}

export type NpcDefinition = {
	id: string,
	displayName: string,
	confirmText: string?, -- defaults to "Talk to <displayName>?"
	start: string, -- key into conversations
	conversations: { [string]: Conversation },
}

export type Phase = "new" | "confirming" | "talking" | "finished" | "closed"

export type Action = "open" | "accept" | "decline" | "advance" | "talkAgain" | "close"

export type State = {
	phase: Phase,
	conversation: string,
	line: number,
}

return {}
