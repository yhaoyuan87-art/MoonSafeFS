import { spawnSync } from 'node:child_process';
const run = spawnSync('moonc', ['-v'], { encoding: 'utf8' });
if (run.error || run.status !== 0) throw new Error('MoonBit compiler is unavailable');
const output = `${run.stdout}\n${run.stderr}`.trim();
console.log(output);
const match = output.match(/v?(\d+)\.(\d+)\.(\d+)(?:-([A-Za-z]+)(\d*)?)?/);
if (!match) throw new Error('Could not parse moonc version');
const [, major, minor, patch, stage, serial] = match;
const stableOrRc3 = !stage || (stage.toLowerCase() === 'rc' && Number(serial) >= 3);
if (Number(major) < 1 || (Number(major) === 1 && Number(minor) === 0 && Number(patch) === 0 && !stableOrRc3)) {
  throw new Error('MoonSafeFS requires moonc 1.0.0-rc3 or newer');
}
