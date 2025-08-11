#! /usr/bin/bash

#------------[ connect database ]-------------------

#------------[ Table Menu ]-------------------------
table_menu() {
    echo ""
    echo "📁 Table Management Menu to database '$dbname'"
    echo "---------------------------"
    echo "1) Create Table"
    echo "2) List Tables"
    echo "3) Drop Table"
    echo "4) Insert into Table"
    echo "5) Select from Table"
    echo "6) Delete from Table"
    echo "7) Update Table"
    echo "8) Back to Main Menu"
    echo "---------------------------"

    read -r -p "Enter your choice [1-8]: " table_choice

    case $table_choice in
        1) create_table ;;
        2) list_tables ;;
        3) drop_table ;;
        4) insert_into_table ;;
        5) select_from_table ;;
        6) delete_from_table ;;
        7) update_table ;;
        8) main_menu ;;
        *) echo "❌ Invalid choice"; table_menu ;;
    esac
}
connect_database() {
    read -p "🔌 Enter the name of the database to connect: " dbname
    dbname=$(tr ' ' '_' <<< "$dbname")

    if [ ! -d "databases/$dbname" ]; then
        echo "❌ Database '$dbname' not found."
        main_menu
        return
    fi

    if [ -z "$(ls -A databases)" ]; then
        echo "📭 No databases available to connect."
        main_menu
        return
    fi
    
    echo "✅ Connected to database '$dbname'"
    current_db="$dbname"
    table_menu
}
#-----------------[Create Table]-----------------------------------
create_table() {
    read -r -p "📄 Enter table name: " table_name
    table_name=$(tr ' ' '_' <<< "$table_name")

    if [[ -z "$table_name" ]]; then
        echo "❌ Table name cannot be empty."
        table_menu; return
    elif [[ "$table_name" =~ [^a-zA-Z0-9_] ]]; then
        echo "❌ Error 0x01: Table name contains invalid characters."
        table_menu; return
    elif [[ "$table_name" =~ ^[0-9] ]]; then
        echo "❌ Error 0x02: Table name cannot start with a number."
        table_menu; return
    elif [[ -f "databases/$current_db/$table_name.table" ]]; then
        echo "❌ Table '$table_name' already exists."
        table_menu; return
    fi

    read -r -p "🔢 How many columns in this table? " col_count
    if ! [[ "$col_count" =~ ^[1-9][0-9]*$ ]]; then
        echo "❌ Invalid number of columns."
        table_menu; return
    fi

    touch "databases/$current_db/$table_name.table"

    for ((i = 1; i <= col_count; i++)); do
        if [[ $i -eq 1 ]]; then
            echo "🔐 First column will be treated as Primary Key (PK)"
        fi

        read -p "📌 Enter name of column #$i: " col_name
        col_name=$(tr ' ' '_' <<< "$col_name")

        if [[ -z "$col_name" || "$col_name" =~ [^a-zA-Z0-9_] || "$col_name" =~ ^[0-9] ]]; then
            echo "❌ Invalid column name."
            ((i--))
            continue
        fi

        read -p "📦 Enter data type for '$col_name' (int/string): " col_type
        if [[ "$col_type" != "int" && "$col_type" != "string" ]]; then
            echo "❌ Invalid type. Allowed: int, string"
            ((i--))
            continue
        fi

        col_constraints=""
        if [[ $i -eq 1 ]]; then
            col_constraints="PK"
        else
            echo "🔧 Choose constraint for '$col_name':"
            echo "1) UNIQUE"
            echo "2) NOT NULL"
            echo "3) BOTH"
            echo "4) None"
            read -r -p "Enter choice [1-4]: " constraint_choice

            case $constraint_choice in
                1) col_constraints="UNIQUE" ;;
                2) col_constraints="NOT_NULL" ;;
                3) col_constraints="UNIQUE,NOT_NULL" ;;
                4) col_constraints="" ;;
                *) echo "❌ Invalid choice. Skipping constraint." ;;
            esac
        fi

        # Final line to store
        echo "$col_name:$col_type:$col_constraints" >> "databases/$current_db/$table_name.table"
    done

    echo "---" >> "databases/$current_db/$table_name.table"

    echo "✅ Table '$table_name' created successfully."
    table_menu
}
#----------------[List Table]--------------------------------------
list_tables() {
    if [[ -z "$current_db" || ! -d "databases/$current_db" ]]; then
        echo "❌ You are not connected to a database!"
        table_menu
        return
    fi

    table_files=($(find "databases/$current_db" -maxdepth 1 -type f -name "*.table"))

    if [[ ${#table_files[@]} -eq 0 ]]; then
        echo "📭 No tables found in database '$current_db'."
    else
        echo "📂 Tables in '$current_db':"
        for file in "${table_files[@]}"; do
            basename "$file" .table
        done
    fi

    table_menu
}
#----------------------[ Drop Table ]---------------------
drop_table() {
    echo "📛 Drop Table"

    table_files=($(find "databases/$current_db" -maxdepth 1 -type f -name "*.table"))

    if [ ${#table_files[@]} -eq 0 ]; then
        echo "❌ No tables found in database '$current_db'."
        return
    fi

    echo "📂 Existing Tables:"
    for file in "${table_files[@]}"; do
        table_name=$(basename "$file" .table)
        echo "- $table_name"
    done

    read -r -p "🗑️ Enter the name of the table to drop: " table_name

    table_path="databases/$current_db/$table_name.table"

    if [[ ! -f "$table_path" ]]; then
        echo "❌ Table '$table_name' does not exist."
    else
        rm "$table_path"
        echo "✅ Table '$table_name' has been deleted."

        table_menu
    fi
}
#-------------[ Insert Into Table ]-----------------------
insert_into_table() {
    echo "📝 Insert Into Table"
    
    read -r -p "📥 Enter table name: " table_name
    table_path="databases/$current_db/$table_name.table"

    if [[ ! -f "$table_path" ]]; then
        echo "❌ Table '$table_name' does not exist."
        return
    fi

    columns=()
    types=()
    constraints=()
    while IFS=':' read -r name type constraint; do
        [[ "$name" == "---" ]] && break
        columns+=("$name")
        types+=("$type")
        constraints+=("$constraint")
    done < "$table_path"

    if [[ ${#columns[@]} -eq 0 ]]; then
        echo "❌ No columns defined in table."
        return
    fi

    while true; do
        echo "➕ Inserting new row..."
        row=()

        for i in "${!columns[@]}"; do
            col="${columns[i]}"
            type="${types[i]}"
            constraint="${constraints[i]}"

    while true; do
        echo -e "\n🔹 Column: $col\n📌 Type: $type | Constraint: $constraint"
        read -p "➡️  Enter value for $col: " value

    # Check Not Null
    if [[ "$constraint" == *"not_null"* && -z "$value" ]]; then
        echo "❗ This field is NOT NULL. You must enter a value."
        continue
    fi

    # Check Data type
    if [[ "$type" == "int" && ! "$value" =~ ^[0-9]+$ ]]; then
        echo "❗ Invalid type. $col must be an integer."
        continue
    elif [[ "$type" == "string" && "$value" =~ [^a-zA-Z0-9_[:space:]] ]]; then
        echo "❗ Invalid characters in string."
        continue
    fi
    # Check Unique 
    if [[ "$constraint" == *"unique"* || "$constraint" == *"pk"* ]]; then
    if awk -F: -v idx=$((i+1)) -v val="$value" '$0 ~ /^---$/ {found=1; next} found && $idx == val {exit 1}' "$table_path"; then
        echo "❗ Value '$value' already exists for UNIQUE or PK column."
        continue
    fi
    fi

    row+=("$value")
    break
    done
    done

    # Add new Line to Table
        echo "${row[*]}" | tr ' ' '|' >> "$table_path"
        echo "✅ Row inserted successfully."

        read -r -p "➕ Do you want to insert another row? (y/n): " again
        [[ "$again" != "y" && "$again" != "Y" ]] && break
    done
    table_menu
}

#---------------------[ Select From Table ]------------------------
select_from_table() {
    echo "🔍 Select From Table"

    table_files=($(find "databases/$current_db" -maxdepth 1 -type f -name "*.table"))

    if [ ${#table_files[@]} -eq 0 ]; then
        echo "❌ No tables found in database '$current_db'."
        return
    fi

    echo "📂 Available Tables:"
    for file in "${table_files[@]}"; do
        table_name=$(basename "$file" .table)
        echo "- $table_name"
    done

    read -p "📥 Enter table name to view data: " table_name
    table_path="databases/$current_db/$table_name.table"

    if [[ ! -f "$table_path" ]]; then
        echo "❌ Table '$table_name' does not exist."
        return
    fi

    # Catsh Name of Columns
    headers=()
    while IFS=':' read -r col type constraint; do
        [[ "$col" == "---" ]] && break
        headers+=("$col")
    done < "$table_path"

    if [[ ${#headers[@]} -eq 0 ]]; then
        echo "❌ No columns found in table definition."
        return
    fi

   
    printf "\n📊 Table: %s\n\n" "$table_name"
    printf "%-1s|" "${headers[@]}"
    echo
    printf '%.0s-' {1..40}
    echo

    awk 'BEGIN {FS=":"} /^---$/ {show=1; next} show { 
        for (i = 1; i <= NF; i++) printf "%-15s", $i
        printf "\n"
    }' "$table_path"

    echo
    table_menu
}
#------------------[ Delete From Table ]-------------------
delete_from_table() {
    echo "🗑️ Delete From Table"
    read -p "📥 Enter table name: " table_name

    table_path="databases/$current_db/$table_name.table"

    if [[ ! -f "$table_path" ]]; then
        echo "❌ Table '$table_name' does not exist."
        table_menu
        return
    fi

    columns=()
    while IFS= read -r line; do
        [[ "$line" == "---" ]] && break
        col_name=$(cut -d ":" -f1 <<< "$line")
        columns+=("$col_name")
    done < "$table_path"

    echo "📋 Available columns:"
    for i in "${!columns[@]}"; do
        echo "$((i + 1))) ${columns[$i]}"
    done

    read -p "🔎 Choose column number to match for deletion: " col_index
    if ! [[ "$col_index" =~ ^[1-9][0-9]*$ ]] || (( col_index > ${#columns[@]} )); then
        echo "❌ Invalid column number."
        table_menu
        return
    fi

    col_name=${columns[$((col_index - 1))]}
    read -r -p "🔑 Enter value to match in '$col_name': " match_value

    header=""
    body=""
    deleted_count=0
    start_copying=0

    while IFS= read -r line; do
        if [[ "$line" == "---" ]]; then
            start_copying=1
            header+="$line"$'\n'
            continue
        fi

        if (( ! start_copying )); then
            header+="$line"$'\n'
        else
            IFS='|' read -ra row <<< "$line"
            if [[ "${row[$((col_index - 1))]}" == "$match_value" ]]; then
                ((deleted_count++))
                continue
            fi
            body+="$line"$'\n'
        fi
    done < "$table_path"

    if (( deleted_count == 0 )); then
        echo "ℹ️ No rows found with '$col_name' = '$match_value'."
    else
        echo "$header$body" > "$table_path"
        echo "✅ $deleted_count row(s) deleted from '$table_name'."
    fi

    table_menu
}
#------------------[ Update Form Table ]-----------------------
# update_table() {
#     echo "✏️ Update From Table"
#     read -p "📥 Enter table name: " table_name

#     table_path="databases/$current_db/$table_name.table"
#     if [[ ! -f "$table_path" ]]; then
#         echo "❌ Table '$table_name' does not exist."
#         table_menu; return
#     fi

#     # Read columns metadata
#     IFS='|' read -r -a columns < "$table_path"

#     echo "📋 Available columns:"
#     for ((i=0; i<${#columns[@]}; i++)); do
#         col_name=$(cut -d':' -f1 <<< "${columns[i]}")
#         echo "$((i+1))) $col_name"
#     done

#     read -r -p "🔍 Enter column name to search in: " search_col
#     read -r -p "🔍 Enter old value to search for: " old_value
#     read -r -p "🆕 Enter new value to update to: " new_value

#     col_index=-1
#     for ((i=0; i<${#columns[@]}; i++)); do
#         col_name=$(cut -d':' -f1 <<< "${columns[i]}")
#         if [[ "$col_name" == "$search_col" ]]; then
#             col_index=$i
#             break
#         fi
#     done

#     if [[ $col_index -eq -1 ]]; then
#         echo "❌ Column '$search_col' not found."
#         table_menu; return
#     fi

#     temp_file=$(mktemp)
#     updated=0

#     while IFS= read -r row; do
#         IFS='|' read -r -a fields <<< "$row"
#         if [[ "${fields[col_index]}" == "$old_value" ]]; then
#             fields[col_index]="$new_value"
#             updated=1
#         fi
#         echo "${fields[*]}" | tr ' ' '|' >> "$temp_file"
#     done < <(tail -n +2 "$table_path")

#     if [[ $updated -eq 1 ]]; then
#         head -n 1 "$table_path" > "$table_path"
#         cat "$temp_file" >> "$table_path"
#         echo "✅ Value updated successfully."
#     else
#         echo "⚠️ No matching value found."
#     fi

#     rm "$temp_file"
#     table_menu
# }
#--------------------------------------------------
#------------------[ Update Table ]-----------------------
update_table() {
    echo -e "${YELLOW}✏️ Update Table${NC}"
    
    # Show available tables
    echo -e "${YELLOW}📂 Available Tables:${NC}"
    tables=($(ls "databases/$current_db"/*.table 2>/dev/null | xargs -n1 basename | sed 's/\.table$//'))
    if [ ${#tables[@]} -eq 0 ]; then
        echo -e "${RED}📭 No tables found!${NC}"
        table_menu
        return
    fi
    
    select table in "${tables[@]}" "Back"; do
        case $REPLY in
            $(( ${#tables[@]}+1 )) ) table_menu; return ;;
            *) 
                table_name="${table}"
                table_path="databases/$current_db/${table_name}.table"
                break ;;
        esac
    done

    # Show table preview
    echo -e "${YELLOW}📄 Table Preview:${NC}"
    head -n 5 "$table_path" 2>/dev/null
    echo -e "${YELLOW}-------------------${NC}"

    # Read column metadata
    columns=()
    while IFS=':' read -r name type constraint; do
        [[ "$name" == "---" ]] && break
        columns+=("$name:$type:$constraint")
    done < "$table_path"

    # Column selection menu
    echo -e "${YELLOW}📋 Available Columns:${NC}"
    for ((i=0; i<${#columns[@]}; i++)); do
        IFS=':' read -r col_name col_type col_constraint <<< "${columns[i]}"
        echo "$((i+1))) ${col_name} (${col_type})"
    done

    # Column number validation
    while true; do
        read -rp $'\e[1;33m🔍 Enter column number: \e[0m' col_number
        if [[ "$col_number" =~ ^[0-9]+$ ]] && (( col_number >= 1 && col_number <= ${#columns[@]} )); then
            break
        fi
        echo -e "${RED}❌ Invalid column number! (1-${#columns[@]})${NC}"
    done

    # Get column details
    col_index=$((col_number-1))
    IFS=':' read -r col_name col_type col_constraint <<< "${columns[col_index]}"

    # Constraint checks
    if [[ "$col_constraint" == *"PK"* ]]; then
        echo -e "${RED}❌ Cannot update primary key column!${NC}"
        table_menu
        return
    fi

    # Value input with type hints
    echo -e "${YELLOW}ℹ️ Column Type: ${col_type}${NC}"
    read -rp $'\e[1;33m🔍 Enter EXACT value to replace: \e[0m' old_value
    read -rp $'\e[1;33m🆕 Enter new value: \e[0m' new_value

    # Type validation
    if [[ "$col_type" == "int" && ! "$new_value" =~ ^[0-9]+$ ]]; then
        echo -e "${RED}❌ Invalid integer value!${NC}"
        table_menu
        return
    fi

    # Unique constraint check
    if [[ "$col_constraint" == *"UNIQUE"* ]]; then
        if awk -F'|' -v col=$((col_index+1)) -v val="$new_value" 'NR>2 && $col == val {exit 1}' "$table_path"; then
            echo -e "${RED}❌ Value must be unique!${NC}"
            table_menu
            return
        fi
    fi

    # Perform update
    temp_file=$(mktemp)
    updated_count=0

    awk -F'|' -v col="$((col_index+1))" -v old="$old_value" -v new="$new_value" '
    BEGIN {OFS=FS}
    {
        if (NR <= 2) {  # Preserve metadata
            print $0
            next
        }
        if ($col == old) {
            $col = new
            updated_count++
        }
        print
    }
    END {
        if (updated_count > 0) {
            printf "\033[33mℹ️ Updated %d row(s)\033[0m\n", updated_count > "/dev/stderr"
        } else {
            printf "\033[31m⚠️ No matching rows found\033[0m\n" > "/dev/stderr"
        }
    }' "$table_path" > "$temp_file"

    # Apply changes
    if diff "$table_path" "$temp_file" >/dev/null; then
        echo -e "${YELLOW}ℹ️ No changes made${NC}"
    else
        mv "$temp_file" "$table_path"
        echo -e "${GREEN}✅ Update successful!${NC}"
    fi

    table_menu
}