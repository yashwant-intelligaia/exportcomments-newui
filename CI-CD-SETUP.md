# CI/CD & Kubernetes deployment

Image: `harbor-ind-s2.intelligaia.com/intelligaia/exportcomments-frontend-newui` (Next.js standalone, port 3000, health at `/api/health`).

Only a dev environment exists: `develop` → namespace `dev`, host `newui-dev.exportcomments.io` (BasicAuth), ArgoCD auto-sync.

Flow: push to `develop` → `deploy.yml` builds the image with dev `NEXT_PUBLIC_*` build args (inlined at build time), pushes to Harbor, bumps the tag in `deploy-k8/env/dev/kustomization.yaml`, ArgoCD syncs.

## Local
```bash
docker build -t exportcomments-frontend-newui .
docker run --rm -p 3000:3000 exportcomments-frontend-newui
curl localhost:3000/api/health
```

## Manual prerequisites
1. **GitHub secrets**: `HARBOR_USERNAME`, `HARBOR_PASSWORD` (robot account with push+pull on project `intelligaia`).
2. **Vault** (KV v2 mount `secrets`):
   - `dev/exportcomments-frontend-newui/harbor`: `DOCKER_SERVER`, `DOCKER_USERNAME`, `DOCKER_PASSWORD` (pull-only robot).
   - `dev/exportcomments-frontend-newui/app`: `BASIC_AUTH_USER`, `BASIC_AUTH_PASSWORD`.
   - Kubernetes-auth role `exportcomments-frontend-newui-dev` (read-only policy on `secrets/data/dev/exportcomments-frontend-newui/*`), bound to ServiceAccount `exportcomments-frontend-newui-dev-eso` in namespace `dev`.
3. **Cluster**: `kubectl apply -f deploy-k8/argocd/dev-application.yaml`; ensure ArgoCD has credentials for the GitHub repo.
4. **DNS**: point `newui-dev.exportcomments.io` at the Traefik ingress (TLS as per the cluster's existing setup).
5. **Figma**: add `https://newui-dev.exportcomments.io/callback` as an allowed OAuth redirect URI.
