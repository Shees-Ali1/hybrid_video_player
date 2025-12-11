# Publishing to pub.dev

This guide will help you publish your `hybrid_video_player` package to pub.dev.

## Prerequisites

1. **pub.dev Account**: Create an account at [pub.dev](https://pub.dev)
2. **Google Account**: You'll need a Google account to sign in
3. **Verified Email**: Make sure your email is verified

## Steps to Publish

### 1. Update Package Information

Before publishing, update the following in `pubspec.yaml`:

- Update `homepage` and `repository` URLs with your actual GitHub repository
- Update `version` number (follow semantic versioning)
- Add your name/email in the author section (optional)

### 2. Verify Package

Run the following commands to verify your package:

```bash
cd hybrid_video_player
flutter pub get
flutter analyze
flutter test
```

### 3. Check Package Format

```bash
flutter pub publish --dry-run
```

This will check your package without actually publishing it. Fix any issues that appear.

### 4. Update README

Make sure your README.md includes:
- Clear description
- Installation instructions
- Usage examples
- API documentation
- License information

### 5. Update LICENSE

Make sure you have a LICENSE file. The default is MIT License.

### 6. Publish to pub.dev

```bash
flutter pub publish
```

You'll be prompted to:
1. Sign in with your Google account
2. Confirm the package details
3. Confirm publishing

### 7. After Publishing

- Your package will be available at: `https://pub.dev/packages/hybrid_video_player`
- It may take a few minutes to appear in search results
- You can update the package by incrementing the version and running `flutter pub publish` again

## Version Management

Follow [semantic versioning](https://semver.org/):
- **MAJOR** (1.0.0): Breaking changes
- **MINOR** (0.1.0): New features, backward compatible
- **PATCH** (0.0.1): Bug fixes, backward compatible

## Important Notes

- Once published, you cannot delete a package version
- You can publish new versions to fix issues
- Make sure to test thoroughly before publishing
- Consider publishing as a pre-release (0.0.1-dev.1) first for testing

## Resources

- [pub.dev Publishing Guide](https://dart.dev/tools/pub/publishing)
- [pub.dev Package Layout](https://dart.dev/tools/pub/package-layout)
- [Semantic Versioning](https://semver.org/)
