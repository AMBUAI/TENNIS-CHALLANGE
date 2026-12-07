import fs from 'fs';
import path from 'path';

let passed = 0;
let failed = 0;

function assert(cond, msg) {
  if (cond) {
    passed++;
    console.log(`[PASS] ${msg}`);
  } else {
    failed++;
    console.error(`[FAIL] ${msg}`);
  }
}

const root = process.cwd();
const filesToScan = [
  'project.godot',
  'scenes/SplashScreen.tscn',
  'scenes/MainMenu.tscn',
  'scenes/MatchScene.tscn',
  'scenes/tests/AcceptanceTestRunner.tscn',
  'scripts/autoload/GameConfig.gd',
  'scripts/autoload/AudioManager.gd',
  'scripts/core/Court.gd',
  'scripts/core/PlayerController.gd',
  'scripts/core/OpponentAI.gd',
  'scripts/core/Projectile.gd',
  'scripts/core/UnlockManager.gd',
  'scripts/core/MatchManager.gd',
  'scripts/core/MatchSceneController.gd',
  'scripts/ui/VirtualJoystick.gd',
  'scripts/ui/BallSidebar.gd',
  'scripts/ui/MatchHUD.gd',
  'scripts/ui/PauseMenu.gd',
  'scripts/ui/ResultScreen.gd',
  'scripts/ui/SplashScreen.gd',
  'scripts/ui/MainMenu.gd',
  'scripts/tests/AcceptanceTestRunner.gd',
];

for (const rel of filesToScan) {
  const full = path.join(root, rel);
  assert(fs.existsSync(full), `File exists: ${rel}`);
  const content = fs.readFileSync(full, 'utf8');
  const refs = content.match(/res:\/\/[A-Za-z0-9_./-]+/g) || [];
  for (const r of refs) {
    const target = path.join(root, r.replace('res://', ''));
    assert(fs.existsSync(target), `Reference valid (${rel} -> ${r})`);
  }
}

// Check PNG and WAV headers
for (const f of fs.readdirSync(path.join(root, 'assets/sprites'))) {
  const buf = fs.readFileSync(path.join(root, 'assets/sprites', f));
  assert(buf[0] === 137 && buf[1] === 80 && buf[2] === 78 && buf[3] === 71, `Valid PNG header: ${f}`);
}
for (const f of fs.readdirSync(path.join(root, 'assets/audio'))) {
  const buf = fs.readFileSync(path.join(root, 'assets/audio', f));
  assert(buf.slice(0, 4).toString('ascii') === 'RIFF' && buf.slice(8, 12).toString('ascii') === 'WAVE', `Valid WAV header: ${f}`);
}

console.log(`=== VERIFICATION SUMMARY: ${passed} PASSED, ${failed} FAILED ===`);
if (failed > 0) process.exit(1);
