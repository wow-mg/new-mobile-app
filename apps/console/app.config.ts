import { ExpoConfig, ConfigContext } from 'expo/config';

type ConsoleExpoConfig = ExpoConfig & { newArchEnabled?: boolean };

function readConfigValue(name: string, fallback: string): string {
  const value = process.env[name];
  const requiresExplicitValue = process.env.EAS_BUILD === 'true'
    || process.env.EXPO_PUBLIC_APP_ENV === 'preview'
    || process.env.EXPO_PUBLIC_APP_ENV === 'production';

  if (value) return value;
  if (!requiresExplicitValue) return fallback;

  throw new Error(`${name} is required for preview, production, and EAS build config.`);
}

export default ({ config }: ConfigContext): ConsoleExpoConfig => ({
  ...config,
  name: readConfigValue('EXPO_PUBLIC_CONSOLE_DISPLAY_NAME', 'Happickle Console'),
  slug: readConfigValue('EXPO_PUBLIC_CONSOLE_SLUG', 'happickle-console'),
  scheme: readConfigValue('EXPO_PUBLIC_CONSOLE_SCHEME', 'happickle-console'),
  newArchEnabled: true,
  ios: { bundleIdentifier: readConfigValue('EXPO_PUBLIC_CONSOLE_IOS_BUNDLE_IDENTIFIER', 'com.template.console') },
  android: { package: readConfigValue('EXPO_PUBLIC_CONSOLE_ANDROID_PACKAGE', 'com.template.console') },
  plugins: ['expo-router'],
});
