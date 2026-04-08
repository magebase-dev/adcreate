<script>
  import { Body, Container, Head, Heading, Html, Preview, Text } from 'svelte-email';

  export let playbook_name = 'AI Search Visibility Playbook';
</script>

<Html lang="en">
  <Head />
  <Preview>Your SEO playbook</Preview>
  <Body style="background:#f8fafc;padding:24px;">
    <Container style="background:#ffffff;border-radius:12px;padding:24px;max-width:560px;margin:0 auto;">
      <Heading as="h1" style="font-size:24px;margin:0 0 12px;color:#0f172a;">SEO Playbook</Heading>
      <Text style="font-size:16px;line-height:1.6;color:#334155;">Your requested playbook is ready: {playbook_name}</Text>
      <Text style="font-size:16px;line-height:1.6;color:#334155;">Use this guide to improve content structure, entity coverage, and schema depth.</Text>
    </Container>
  </Body>
</Html>
