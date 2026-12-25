import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';

// Appwrite is used only for sign-in. Production builds must not point any
// feature (translate, voice, AI Studio) at the removed Appwrite Functions;
// release builds default to the Cloudflare Worker routes.
const buildFiles = [
  'scripts/build_web.sh',
  'scripts/build_playstore_bundle.sh',
  'scripts/deploy_web_cloudflare.sh',
  '.github/workflows/build-apk.yml',
  '.github/workflows/deploy-web.yml',
  '.github/workflows/release-checklist.yml',
];

for (const path of buildFiles) {
  test(`${path} does not route features to Appwrite Functions`, () => {
    const source = fs.readFileSync(path, 'utf8');
    assert.doesNotMatch(source, /SANTALI_VOICE_FUNCTION_ID|AI_STUDIO_FUNCTION_ID/);
    assert.doesNotMatch(source, /TRANSLATE_URL/);
    assert.doesNotMatch(source, /\/functions\/[^/\s]+\/executions/);
  });
}

test('every Release Please release builds the signed Play bundle', () => {
  const release = fs.readFileSync('.github/workflows/release-please.yml', 'utf8');
  const build = fs.readFileSync('.github/workflows/build-apk.yml', 'utf8');
  assert.match(release, /release_created: \$\{\{ steps\.release\.outputs\.release_created \}\}/);
  assert.match(release, /if: needs\.release-please\.outputs\.release_created == 'true'/);
  assert.match(release, /uses: \.\/\.github\/workflows\/build-apk\.yml/);
  assert.match(build, /^ {2}workflow_call:$/m);
  assert.match(build, /build_playstore_bundle\.sh appbundle/);
  assert.match(build, /verify_android_signing_certificate\.sh dist\/app-release\.aab/);
});
