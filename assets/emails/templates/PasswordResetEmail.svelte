<script>
  import { Body, Button, Container, Head, Heading, Hr, Html, Preview, Text } from 'svelte-email';

  export let reset_url = '#';
  export let expires_in_minutes = 60;
  export let user_name = 'there';
</script>

<Html lang="en">
  <Head />
  <Preview>Reset your AutoPublish AI password</Preview>
  <Body style="background:#f4f6fb;padding:24px;">
    <Container style="background:#ffffff;border-radius:12px;padding:24px;max-width:560px;margin:0 auto;">
      <Heading as="h1" style="font-size:24px;margin:0 0 12px;color:#0f172a;">Reset Password</Heading>
      <Text style="font-size:16px;line-height:1.6;color:#334155;">Hi {user_name}, we received a request to reset your password.</Text>
      <Button href={reset_url} style="background:#2563eb;color:#ffffff;padding:12px 18px;border-radius:8px;text-decoration:none;display:inline-block;">Reset Password</Button>
      <Text style="font-size:14px;line-height:1.6;color:#64748b;">This link expires in {expires_in_minutes} minutes. If you did not request this, ignore this message.</Text>
      <Hr style="margin:20px 0;border-color:#e2e8f0;" />
      <Text style="font-size:12px;color:#94a3b8;">AutoPublish AI Security</Text>
    </Container>
  </Body>
</Html>
