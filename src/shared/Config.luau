--!strict
-- Numbers you are most likely to want to tune.
return {
	VoteSeconds = 20,
	ReadySeconds = 6,
	-- A pause to enjoy what you made before the podium.
	FinishSeconds = 4,
	ResultsSeconds = 12,

	-- Points for 1st, 2nd and 3rd, then for everyone else who scored.
	PlacePoints = { 100, 70, 50 },
	ParticipationPoints = 25,
	-- Alone on a server you earn this share of the points, and no win.
	SoloMultiplier = 0.5,

	MaxPlots = 16,
	PlotRadius = 75,
	PlazaRadius = 42,
	WorldRadius = 195,

	CarryLimit = 1,
	PickupDistance = 6,
	DeliverDistance = 12,

	PhotoDistance = 24,
	PhotoCooldown = 1,
	PhotoTargets = 4,
	PhotoPoseSeconds = 10,

	FireworkDistance = 6,
	FireworkLightSeconds = 0.9,

	GoldenChance = 0.1,
	GoldenValue = 3,

	SaveEverySeconds = 120,
	LeaderboardEverySeconds = 90,
}
