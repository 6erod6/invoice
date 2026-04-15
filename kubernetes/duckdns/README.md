# DuckDNS updater

This manifest deploys a CronJob that updates a DuckDNS record every 5 minutes from inside the cluster.

## What this does

- Keeps a DuckDNS subdomain pointed at your current public IP.
- Lets you use that DuckDNS hostname as a stable dynamic DNS target.

## What this does not do

- DuckDNS does not host the apex domain `greatoutdoorsboulder.com` directly.
- Your domain registrar or DNS provider must still point `greatoutdoorsboulder.com` or `www.greatoutdoorsboulder.com` to the right public address.
- Your router/firewall must forward inbound TCP 80 to this machine so traffic can reach the kind cluster.

## Required environment variables

- `DUCKDNS_DOMAINS`: DuckDNS subdomain name, without `.duckdns.org`
- `DUCKDNS_TOKEN`: DuckDNS token
- `DUCKDNS_UPDATE_IP`: optional explicit public IP; leave unset to let DuckDNS infer it

## Deploy

```bash
export DUCKDNS_DOMAINS=your-subdomain
export DUCKDNS_TOKEN=your-token
bash kubernetes/utilities/deploy_duckdns.sh
```

## Domain wiring for greatoutdoorsboulder.com

Use one of these options at your registrar:

1. Point `greatoutdoorsboulder.com` directly to your public IP with an `A` record and let DuckDNS serve only as a fallback dynamic DNS name.
2. Point `www.greatoutdoorsboulder.com` to `your-subdomain.duckdns.org` with a `CNAME` record and redirect the apex domain to `www`.

If your DNS provider supports `ALIAS` or `ANAME` records at the zone apex, you can map `greatoutdoorsboulder.com` to the DuckDNS hostname that way instead of using `www`.