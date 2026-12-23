import { fileURLToPath } from 'node:url';
import type { E2EConfig } from 'e2e';
import { mobile } from '@e2e-dev/mobile';

const apkPath = fileURLToPath(
  new URL('../build/app/outputs/apk/debug/app-debug.apk', import.meta.url),
);

export default {
  tests: ['tests/cloudfiles*.e2e.ts'],
  targets: [
    {
      name: 'cloudfiles-android',
      engine: mobile({
        platform: 'android',
        device: process.env.ORBIT_E2E_DEVICE,
      }),
      app: {
        bundleId: 'com.bootscreen.cloudfiles',
        appPath: apkPath,
        permissions: { notifications: 'grant' },
      },
    },
  ],
  workers: 1,
  timeout: 180_000,
  actionTimeout: 60_000,
  assertionTimeout: 15_000,
} satisfies E2EConfig;
