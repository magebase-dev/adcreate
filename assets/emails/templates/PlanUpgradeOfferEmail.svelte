<script>
  import { Body, Button, Container, Head, Heading, Html, Preview, Text } from 'svelte-email';

  export let upgrade_url = '#';
  export let plan_name = 'Advanced';
</script>

<Html lang="en">
  <Head />
  <Preview>Unlock managed themes</Preview>
  <Body style="background:#f8fafc;padding:24px;">
    <Container style="background:#ffffff;border-radius:12px;padding:24px;max-width:560px;margin:0 auto;">
      <Heading as="h1" style="font-size:24px;margin:0 0 12px;color:#0f172a;">Upgrade Offer</Heading>
      <Text style="font-size:16px;line-height:1.6;color:#334155;">Upgrade to {plan_name} to enable managed themes, higher quotas, and stronger SEO defaults.</Text>
      <Button href={upgrade_url} style="background:#7c3aed;color:#ffffff;padding:12px 18px;border-radius:8px;text-decoration:none;display:inline-block;">Upgrade Now</Button>
    </Container>
  </Body>
</Html>
