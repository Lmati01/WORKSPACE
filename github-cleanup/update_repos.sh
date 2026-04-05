#!/bin/bash

for dir in */; do
  cd "$dir"

  echo "Processing $dir"

  # Skip if no git repo
  if [ ! -d ".git" ]; then
    cd ..
    continue
  fi

  # Replace README if missing or empty
  if [ ! -f "README.md" ] || [ ! -s "README.md" ]; then
    cp ../README_TEMPLATE.md README.md
    sed -i "s/{{PROJECT_NAME}}/$dir/g" README.md
  fi

  # Add .gitignore if missing
  if [ ! -f ".gitignore" ]; then
    echo "node_modules/" >> .gitignore
    echo ".env" >> .gitignore
  fi

  git add .
  git commit -m "chore: improve repo structure" || echo "Nothing to commit"
  git push

  cd ..

