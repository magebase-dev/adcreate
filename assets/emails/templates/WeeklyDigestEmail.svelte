<script>
  import { Body, Container, Head, Heading, Html, Preview, Text } from 'svelte-email';

  export let top_keyword = 'autonomous blogging';
  export let published_count = 0;
  export let visibility_score = 0;
</script>

<Html lang="en">
  <Head />
  <Preview>Your weekly digest</Preview>
  <Body style="background:#f8fafc;padding:24px;">
    <Container style="background:#ffffff;border-radius:12px;padding:24px;max-width:560px;margin:0 auto;">
      <Heading as="h1" style="font-size:24px;margin:0 0 12px;color:#0f172a;">Weekly Digest</Heading>
      <Text style="font-size:16px;line-height:1.6;color:#334155;">Top keyword trend: {top_keyword}</Text>
      <Text style="font-size:16px;line-height:1.6;color:#334155;">Articles published: {published_count}</Text>
      <Text style="font-size:16px;line-height:1.6;color:#334155;">AI visibility score: {visibility_score}</Text>
    </Container>
  </Body>
</Html>
