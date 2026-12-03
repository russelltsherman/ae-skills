#!/usr/bin/env bash
set -euo pipefail
git init -q -b main
mkdir -p scripts
printf '# ops-tools\nMisc scripts for the platform team.\n' > README.md
printf '#!/usr/bin/env bash\n# rotate on-call\necho rotating\n' > scripts/rotate.sh
git add -A && git -c user.name=eval -c user.email=eval@example.invalid commit -q -m initial
