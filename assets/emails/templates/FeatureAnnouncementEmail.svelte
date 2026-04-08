<script>
  import { Body, Container, Head, Heading, Html, Preview, Text } from 'svelte-email';

  export let value_prop = 'New automation features are now available.';
</script>

<Html lang="en">
  <Head />
  <Preview>New features are live</Preview>
  <Body style="background:#f8fafc;padding:24px;">
    <Container style="background:#ffffff;border-radius:12px;padding:24px;max-width:560px;margin:0 auto;">
      <Heading as="h1" style="font-size:24px;margin:0 0 12px;color:#0f172a;">Feature Announcement</Heading>
      <Text style="font-size:16px;line-height:1.6;color:#334155;">{value_prop}</Text>
      <Text style="font-size:16px;line-height:1.6;color:#334155;">Try the updated publishing and SEO workflows directly in your dashboard.</Text>
    </Container>
  </Body>
</Html>
