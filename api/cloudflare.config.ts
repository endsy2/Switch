import { bindings, defineConfig } from 'cf/config'
import * as entrypoint from './src/index.ts' with { type: 'cf-worker' }

export default defineConfig({
  worker: {
    name: 'switch-api',
    compatibilityDate: '2026-12-17',
    entrypoint,
    env: {
      // ponytail: placeholder local-only ID; replace with the real D1 UUID when provisioning for deploy.
      DB: bindings.d1({ id: 'f8616f44-cfba-441a-a2d1-6463001fdd9d' }),
      DOCS: bindings.r2(),
      ENV: bindings.text('dev'),
    }
  }
})
