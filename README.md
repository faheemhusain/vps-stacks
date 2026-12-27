# VPS Stack

This contains compose files, make files and configurations that make personal selfhosted stack.


## Usage

Commands to be run from the root:


```bash
make -C vps-stacks/<project_folder>/ ps
make -C vps-stacks/<project_folder>/ up
make -C vps-stacks/<project_folder>/ down
make -C vps-stacks/<project_folder>/ restart
make -C vps-stacks/<project_folder>/ config
make -C vps-stacks/<project_folder>/ logs
make -C vps-stacks/<project_folder>/ backup
make -C vps-stacks/<project_folder>/ restore BACKUP=<backup_folder>
```
