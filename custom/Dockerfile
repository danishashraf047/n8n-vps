# Use official n8n image as base
FROM n8nio/n8n:latest

# Switch to root to install packages
USER root

# Create a custom node_modules directory for external packages
RUN mkdir -p /usr/local/lib/node_modules/n8n-custom-modules

# ===== EDIT THIS LIST TO ADD MORE PACKAGES =====
# Add your npm packages here, separated by spaces
ARG NPM_PACKAGES="@faker-js/faker lodash axios bcrypt dummy"

# Install packages in the custom directory
RUN cd /usr/local/lib/node_modules/n8n-custom-modules && \
    npm init -y && \
    npm install ${NPM_PACKAGES}

# Automatically create symlinks for all installed packages
RUN cd /usr/local/lib/node_modules/n8n-custom-modules/node_modules && \
    for package in */; do \
        package_name="${package%/}"; \
        ln -sf "/usr/local/lib/node_modules/n8n-custom-modules/node_modules/$package_name" \
               "/usr/local/lib/node_modules/n8n/node_modules/$package_name"; \
    done && \
    # Handle scoped packages (like @faker-js)
    for scope in @*/; do \
        if [ -d "$scope" ]; then \
            scope_name="${scope%/}"; \
            mkdir -p "/usr/local/lib/node_modules/n8n/node_modules/$scope_name"; \
            for package in "$scope"*/; do \
                package_name=$(basename "$package"); \
                ln -sf "/usr/local/lib/node_modules/n8n-custom-modules/node_modules/$scope_name/$package_name" \
                       "/usr/local/lib/node_modules/n8n/node_modules/$scope_name/$package_name"; \
            done; \
        fi; \
    done

# Switch back to n8n user
USER node