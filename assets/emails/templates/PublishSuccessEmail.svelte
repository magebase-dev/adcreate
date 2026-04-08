<script>
  import { Body, Button, Container, Head, Heading, Html, Preview, Text } from 'svelte-email';

  export let article_title = 'Your article';
  export let published_url = '#';
  export let article_slug = 'article';
</script>

<Html lang="en">
  <Head />
  <Preview>Your article is live</Preview>
  <Body style="background:#f8fafc;padding:24px;">
    <Container style="background:#ffffff;border-radius:12px;padding:24px;max-width:560px;margin:0 auto;">
      <Heading as="h1" style="font-size:24px;margin:0 0 12px;color:#0f172a;">Article Published</Heading>
      <Text style="font-size:16px;line-height:1.6;color:#334155;">{article_title} is now live.</Text>
      <Text style="font-size:14px;color:#64748b;">Slug: {article_slug}</Text>
      <Button href={published_url} style="background:#16a34a;color:#ffffff;padding:12px 18px;border-radius:8px;text-decoration:none;display:inline-block;">View Live Post</Button>
    </Container>
  </Body>
</Html>
