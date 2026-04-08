<script>
  import {
    Body,
    Button,
    Container,
    Head,
    Heading,
    Html,
    Preview,
    Text,
  } from "svelte-email";

  export let confirm_url = "#";
  export let user_name = "there";
  export let workspace_name = "your workspace";
</script>

<Html lang="en">
  <Head />
  <Preview>Confirm your AutoPublish AI account</Preview>
  <Body style="background:#f4f6fb;padding:24px;">
    <Container
      style="background:#ffffff;border-radius:12px;padding:24px;max-width:560px;margin:0 auto;"
    >
      <Heading as="h1" style="font-size:24px;margin:0 0 12px;color:#0f172a;"
        >Confirm your email</Heading
      >
      <Text style="font-size:16px;line-height:1.6;color:#334155;"
        >Hi {user_name}, your AutoPublish AI workspace
        <strong>{workspace_name}</strong> is ready. Confirm this email address to
        activate sign in.</Text
      >
      <Button
        href={confirm_url}
        style="background:#2563eb;color:#ffffff;padding:12px 18px;border-radius:8px;text-decoration:none;display:inline-block;"
        >Confirm Email</Button
      >
      <Text style="font-size:14px;line-height:1.6;color:#64748b;"
        >This link expires in 24 hours. If you did not create this account,
        ignore this message.</Text
      >
    </Container>
  </Body>
</Html>
