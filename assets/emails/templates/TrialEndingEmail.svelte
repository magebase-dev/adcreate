<script>
  import { Body, Button, Container, Head, Heading, Html, Preview, Text } from 'svelte-email';

  export let trial_end_date = 'soon';
  export let upgrade_url = '#';
</script>

<Html lang="en">
  <Head />
  <Preview>Your trial ends soon</Preview>
  <Body style="background:#f8fafc;padding:24px;">
    <Container style="background:#ffffff;border-radius:12px;padding:24px;max-width:560px;margin:0 auto;">
      <Heading as="h1" style="font-size:24px;margin:0 0 12px;color:#0f172a;">Trial Ending</Heading>
      <Text style="font-size:16px;line-height:1.6;color:#334155;">Your trial ends on {trial_end_date}. Upgrade to keep automation running.</Text>
      <Button href={upgrade_url} style="background:#f97316;color:#ffffff;padding:12px 18px;border-radius:8px;text-decoration:none;display:inline-block;">Upgrade Plan</Button>
    </Container>
  </Body>
</Html>
