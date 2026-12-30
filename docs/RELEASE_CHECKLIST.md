# MANDY AI release checklist

## Secrets and infrastructure
- [ ] Generate a unique JWT_SECRET with at least 32 random bytes.
- [ ] Add OpenAI API key only to backend secret storage.
- [ ] Deploy backend behind HTTPS.
- [ ] Use managed PostgreSQL and enable backups.
- [ ] Restrict CORS to required origins.
- [ ] Configure rate limiting and request-size limits at the gateway.
- [ ] Configure monitoring, alerting and redacted logs.

## Mobile
- [ ] Run flutter pub get.
- [ ] Run flutter analyze and flutter test.
- [ ] Verify Android microphone and internet permissions.
- [ ] Verify iOS microphone and speech recognition usage descriptions.
- [ ] Test speech locale and female voice availability on target devices.
- [ ] Test app lifecycle, audio interruptions and permission denial.
- [ ] Configure application ID / bundle ID, icons, signing and store metadata.

## Privacy and safety
- [ ] Publish privacy policy and terms.
- [ ] Explain what is sent to the AI provider.
- [ ] Provide account deletion and memory deletion.
- [ ] Set retention policy for conversations.
- [ ] Obtain consent before recording/transcribing.
- [ ] Confirm user data isolation with automated tests.
