# Shared shell functions, sourced by ~/.zshrc.

# Git worktree management
function create-worktree() {
  if [ -z "$1" ]; then
    echo "Error: Branch name is required"
    echo "Usage: create-worktree branch_name"
    return 1
  fi

  local branch_name="$1"
  local current_dir parent_dir subtree_dir project_dir dir_name branch_folder

  # Get current directory name (project name)
  current_dir=$(basename "$(pwd)")

  # Get parent directory
  parent_dir=$(dirname "$(pwd)")

  # Create worktree directory if it doesn't exist
  subtree_dir="${parent_dir}/worktree"
  if [ ! -d "$subtree_dir" ]; then
    echo "Creating worktree directory at $subtree_dir"
    mkdir -p "$subtree_dir"
  fi

  # Create project directory in subtree directory
  project_dir="${subtree_dir}/${current_dir}"
  if [ ! -d "$project_dir" ]; then
    echo "Creating project directory at $project_dir"
    mkdir -p "$project_dir"
  fi

  # Replace / with - in the branch name for the directory name
  dir_name=${branch_name//\//-}
  branch_folder="${project_dir}/${dir_name}"

  # Add new worktree
  echo "Creating worktree for branch $branch_name at $branch_folder"
  git worktree add -b "$branch_name" "$branch_folder"

  # Find all ignored files and folders in the root excluding node_modules
  echo "Copying ignored files to the new worktree"
  git ls-files --others --ignored --exclude-standard | grep -v node_modules | while IFS= read -r file; do
    # Skip dist/ and build/ directories
    if [[ "$file" == *"/dist/"* ]] || [[ "$file" == *"/build/"* ]]; then
      continue
    fi

    if [ -f "$file" ]; then
      local file_parent_dir
      file_parent_dir=$(dirname "$file")
      if [ "$file_parent_dir" != "." ]; then
        mkdir -p "$branch_folder/$file_parent_dir"
      fi

      cp "$file" "$branch_folder/$file"
      echo "Copied $file to $branch_folder/$file"
    else
      echo "Skipping $file (not found)"
    fi
  done

  # If any Claude code files are present, copy over
  if [ -d ".claude" ]; then
    cp -r ".claude" "$branch_folder/"
    echo "Copied .claude directory to $branch_folder"
  fi

  if [ -f "Claude.md" ]; then
    cp "Claude.md" "$branch_folder/"
    echo "Copied Claude.md to $branch_folder"
  fi

  echo "Worktree created successfully at $branch_folder"
  echo "Navigate to the worktree with: cd $branch_folder"
}
