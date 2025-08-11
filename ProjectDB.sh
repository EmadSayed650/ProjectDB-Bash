#!/bin/bash

# source "$(dirname "$0")/InserToTable.sh"
cd "$(dirname "${BASH_SOURCE[0]}")"
source ./ConnectDB.sh

# type connect_database

mkdir -p databases  
#------------[ Create DataBase ]-------------------
create_database() {
    read -r -p "Enter the name of the database: " dbname
# To replace any space to underscore
    dbname="${dbname// /_}"
    echo dbname="$dbname"
   if [[ -z "$dbname" ]]; then
        echo "❌ Database name cannot be empty."
    elif [[ $dbname =~ ^[0-9] ]]; then
        echo "❌ Erorr 0x01 : Invaild DB Name: Star With Number "
# To Delete Any Special Character
    elif [[ $dbname =~ [^a-zA-Z0-9_] ]]; then
        echo "❌ Erorr 0x02 : Invaild DB Name: Contains Spacial Characters"
    elif [[ -d "databases/$dbname" ]]; then
        echo "❌ Database '$dbname' already exists."
    else
       mkdir -p "databases/$dbname"
        echo "✅ Database '$dbname' created successfully."
    fi
    main_menu
}
#------------[ List DataBases ]-------------------
list_databases() {
    if [ ! -d "databases" ]; then
        echo "❌ Databases folder not found!"
    elif [ -z "$(ls -A databases)" ]; then
        echo "📭 No databases found."
    else
        echo "📂 Existing Databases:"
        ls -1 databases/
    fi
    main_menu
}

#------------[ Drop DataBase ]---------------------
drop_database() {
    if [ ! -d "databases" ]; then
        echo "❌ No databases directory found."
        main_menu
        return
    fi

    if [ -z "$(ls -A databases)" ]; then
        echo "📭 No databases to drop."
        main_menu
        return
    fi

    echo "🗃️ Available Databases:"
    ls -1 databases
    echo

    read -r -p "Enter the name of the database to drop: " dbname

 
    if [[ -z "$dbname" ]]; then
        echo "❌ Error: Database name cannot be empty."
        main_menu
        return
    fi

    if [ ! -d "databases/$dbname" ]; then
        echo "❌ Database '$dbname' does not exist."
        main_menu
        return
    fi

    read -r -p "⚠️ Are you sure you want to delete '$dbname'? (y/n): " confirm
    case $confirm in
        [Yy])
            rm -r "databases/$dbname"
            echo "🗑️ Database '$dbname' has been deleted."
            ;;
        *)
            echo "❎ Deletion cancelled."
            ;;
    esac

    main_menu
}
#------------[ Main Menu ]----------------------------
main_menu() {
    echo "========================"
    echo "   Welcome to BashDB   "
    echo "========================"
    echo "1) Create Database"
    echo "2) List Databases"
    echo "3) Connect to Database"
    echo "4) Drop Database"
    echo "5) Exit"
    echo "------------------------"
    read -r -p "Enter your choice [1-5]: " choice

    case $choice in
        1) create_database ;;
        2) list_databases ;;
        3) connect_database ;;
        4) drop_database ;;
        5) echo "Goodbye!"; exit 0 ;;
        *) echo "Invalid choice. Try again."; main_menu ;;
    esac
}

main_menu
