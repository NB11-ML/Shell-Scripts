#!/bin/bash
read -p "Enter the Dir name: " dir_name

read -p "Enter the path: " path_name

mkdir -p "$path_name/$dir_name"

echo -e "\n\nDir $dir_name is created under $path_name \n\nDir=$dir_name \nPath=$path_name\n\n"

ls -l "$path_name"
 
