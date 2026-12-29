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
		AttackRange = 150,
		FirstWaveDelay = 7,
		WaveInterval = 14,
		EnemiesPerWave = 3,
		ObstacleHealth = 110,
		ObstacleReward = 15,
		FirstObstacleDelay = 4,
		ObstacleInterval = 18,
		CoinPickupReward = 10,
		FirstCoinPickupDelay = 3,
		CoinPickupInterval = 8,
	},
	Progression = {
		LevelLength = 900,
		LevelCompletionCoins = 100,
		EnemyDefeatCoins = 25,
	},
	Upgrades = {
		DamageBaseCost = 150,
		DamageCostGrowth = 1.6,
		DamagePerLevelBonus = 0.25,
		ArmyBaseCost = 200,
		ArmyCostGrowth = 1.7,
	},
}

return GameConfig
