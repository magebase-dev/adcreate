<script>
  import { Body, Button, Container, Head, Heading, Html, Preview, Text } from 'svelte-email';

  export let user_name = 'there';
  export let workspace_name = 'your workspace';
  export let dashboard_url = '#';
</script>

<Html lang="en">
  <Head />
  <Preview>Welcome to AutoPublish AI</Preview>
  <Body style="background:#f8fafc;padding:24px;">
    <Container style="background:#ffffff;border-radius:12px;padding:24px;max-width:560px;margin:0 auto;">
      <Heading as="h1" style="font-size:24px;margin:0 0 12px;color:#0f172a;">Welcome, {user_name}</Heading>
      <Text style="font-size:16px;line-height:1.6;color:#334155;">Your workspace <strong>{workspace_name}</strong> is ready.</Text>
      <Text style="font-size:16px;line-height:1.6;color:#334155;">Start with keyword research, generate briefs, draft articles, then publish at scale.</Text>
      <Button href={dashboard_url} style="background:#0ea5e9;color:#ffffff;padding:12px 18px;border-radius:8px;text-decoration:none;display:inline-block;">Open Dashboard</Button>
    </Container>
  </Body>
</Html>
