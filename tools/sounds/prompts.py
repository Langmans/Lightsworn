"""What each sound is asked for, how often, and where it moves: seconds and place, -1 left to 1 right."""

END = " Fantasy game interface sound effect, one single short sound, clean and dry, starts at once, no music, no voice."
PROMPTS = {
    "righteousness-soon": "A holy electric hum with small lightning crackles that flickers twice and weakens, bright and shimmering, like a charge about to run out.",
    "righteousness-gone": "A short bright lightning zap that fizzles out into a few falling sparks and silence.",
    "command-soon": "A deep warm metallic hum of a blessed warhammer that pulses twice and weakens, with a faint church bell overtone.",
    "command-gone": "One heavy muffled hammer blow on an anvil, the glowing metal ring dying away quickly.",
}
SEEDS = [1, 2, 3]
SECONDS = 2.0
PATHS = {
    "righteousness-soon": [(0, -0.7), (0.75, -0.7), (1, 0.7)],  # a spark that jumps over
    "righteousness-gone": [(0, -0.8), (0.9, 0.8)],
    "command-soon": [(0, 0)],  # a hammer falls right in front of you
    "command-gone": [(0, 0)],
}
