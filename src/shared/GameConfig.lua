--!strict

local GameConfig = {
	Movement = {
		ForwardSpeed = 24,
		SideSpeed = 18,
		MaxSideOffset = 34,
	},
	World = {
		SectionLength = 200,
		FloorWidth = 90,
		FloorThickness = 2,
	},
	Army = {
		StartingFollowers = 4,
	},
	Combat = {
		EnemyHealth = 42,
		DamagePerWizard = 8,
		AttackRange = 110,
		FirstWaveDelay = 7,
		WaveInterval = 14,
		EnemiesPerWave = 3,
	},
	Progression = {
		LevelLength = 900,
		LevelCompletionCoins = 100,
		EnemyDefeatCoins = 25,
	},
}

return GameConfig
