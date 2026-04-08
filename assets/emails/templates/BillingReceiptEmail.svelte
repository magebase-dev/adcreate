<script>
  import { Body, Container, Head, Heading, Html, Preview, Text } from 'svelte-email';

  export let amount = '$0.00';
  export let plan_name = 'Plan';
  export let billing_date = 'Today';
</script>

<Html lang="en">
  <Head />
  <Preview>Your billing receipt</Preview>
  <Body style="background:#f8fafc;padding:24px;">
    <Container style="background:#ffffff;border-radius:12px;padding:24px;max-width:560px;margin:0 auto;">
      <Heading as="h1" style="font-size:24px;margin:0 0 12px;color:#0f172a;">Billing Receipt</Heading>
      <Text style="font-size:16px;line-height:1.6;color:#334155;">Plan: {plan_name}</Text>
      <Text style="font-size:16px;line-height:1.6;color:#334155;">Amount: {amount}</Text>
      <Text style="font-size:16px;line-height:1.6;color:#334155;">Date: {billing_date}</Text>
    </Container>
  </Body>
</Html>
