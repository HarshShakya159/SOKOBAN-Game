# CREATOR/NAME: HARSH SHAKYA 
# EMAIL: H.SHAKYA@MAIL.UTORONTO.CA
############################################################################################################################################## 
# Enhancements (3 in total)

# Though 1,2 Can be thought as One Major Enhancement, 3 was listed as a suggested Enhancement in the instructions

# 1. Enhancement 1: SOKOBAN CONTROL TERMINAL
#      $$$$$ [LINE 102 - 404] $$$$$
#    - This feature allows the player to interact with a terminal-like control interface at the start of the game.
#    - Through this terminal, players can:
#      1. Manually input a grid size and its own seed to generate even more random positions
#      2. Generate a symmetrical grid.
#      3. Exit the game.
#    - This enhancement provides flexibility, allowing customized game setups for enhanced gameplay.
#
# 2. Enhancement 2: MANUAL SEED INPUT FROM USER (Techincally Part of Enhancement 1) 
#      $$$$$ [LINE 225 - 292] $$$$$, then the Intialize Seed function (Line 383-404) which uses the input from the User if they chose to input a seed
#    - This feature enables the player to input a custom seed for the random number generator (RNG).
#    - By entering a seed, the game can create more random and varied initial placements of the player, box, and target.
#    - This option allows players to control the randomness, making it possible to replay specific configurations by reusing the same seed.
# 
# 3. Enhancement 3: A NUMERIC MOVE COUNTER OF THE PLAYER:
#      $$$$$ [LINE 1765 - 1861] $$$$$
#    - Tracks the number of moves the player makes during a session.
#    - Resets when the game is reset, providing accurate tracking for each new attempt
#    - Is Shown to the user each time the user inputs a valid move W A S D, and will also count if the User pushes P into the wall or the BOX into the wall
#    - Adds a layer of challenge, allowing players to monitor performance and aim for fewer moves to reach the target.
#
# These enhancements add customization options, user control, and gameplay feedback, significantly improving the base Sokoban game experience.
############################################################################################################################################## 

############################################################################################################################################## 
# RANDOM NUMBER GENERATOR, I used the XORSHIFT-32 Algorithm [AT THE END OF CODE, OR LINE 1872 - 1899]
#   - Used the help of LLMs to convert the C code into assembly code for the XORSHIFT 32 ALGORITHM
# Used XORSHIFT-32 beacuse LCG was sadly not working properly despite trying to fix it for like 3 days
# CITATION: LLMS, https://en.wikipedia.org/wiki/Xorshift (the xorshit-32 code is in there in C)
############################################################################################################################################## 



.data
seed:                   .word 0                # Initialize seed to 0 (will be set based on grid size and user seed)
gridsize:               .word 0, 0             # Grid size N x M (input by user or symmetrical)
# N = WIDTH, M = HEIGHT
number_of_moves:        .word 0                # Initialize move counter to 0
user_seed_option:       .word 0                # User decides to input seed or not
user_seed:              .word 0                # User-provided seed
grid:                   .space 12500           # Reserve space for the grid (up to 48x255 cells) + extra, width > 48 glitches out my grid
int_buffer:             .space 11              # This is used in the print move counter functions to convert the .word value into a numeric value

# ALL STRINGS USED
menu_prompt:            .string "\n#### [SOKOBAN CONTROL TERMINAL BY HARSH SHAKYA] ####\nChoose grid generation option\n1. Manual Input of [Height & Width] and SEED upon request\n2. Enter a Number to create a Symmetrical Grid [NxN GRID]\n3. Exit the Sokoban Game\nEnter your choice: "
prompt_width_msg:       .string "Enter Board Width in RANGE [4, 48]: "
prompt_height_msg:      .string "Enter Board Height in RANGE [4, Any Number]: "
prompt_sym_grid_size:   .string "Enter BOARD Size for a symmetrical grid. Must be in Range [4,48]: "
prompt_seed_option_msg: .string "Do you want to enter a seed? [1 = YES, 0 = NO]: "
prompt_seed_msg:        .string "Enter a seed value of any size [i.e 3239128392 or 7 or 943923 etc.]: "
invalid_choice:         .string "Invalid. Please try again.\n"
error_width_message:    .string "Error: Grid width must at least be 4. Please enter a valid width [4, 48]\n"
error_height_message:   .string "Error: Grid height must at least be 4. Please enter a valid height [4, Any Number]\n"
error_sym_grid_size:    .string "Error: Symmetrical Grid size must be at least 4 and lower than 49. Enter a Number in range [4, 48]\n"
board_string:           .string "GAME BOARD TAKING PLACE BELOW\n"
move_prompt_msg:        .string "Enter your move [USE CAPITALS ONLY]: \nW = UP \nA = LEFT \nS = DOWN \nD = RIGHT \nR = RESTART/RESET TO ORIGINAL GRID\nE = Exit the Program\nEnter Here: "
victory_message:        .string "##### [YOU HAVE WON THE GAME] #####\n"
invalid_move_msg:       .string "\n#### [THERE IS A WALL BLOCKING YOUR CURRENT MOVE] ####\n"
invalid_choice_msg:     .string "\n#### [Please Enter either W/A/S/D to move or R/E to reset or Exit Game] ####\n"
move_counter_msg:       .string "Current # of Moves: "
invalid_seed_option_msg:.string "Invalid input. Please enter [1 = YES, 0 = NO].\n"
exit_program_msg:       .string "#### THE SOKOBAN GAME HAS BEEN TERMINATED #### "

.equ DOT,      0x2E         # '.' for empty space in the grid
.equ BORDER,   0x23         # '#' for the border or WALL
.equ SPACE,    0x20         # ' ' for space
.equ BOX,      0x42         # 'B' for box
.equ TARGET,   0x24         # '$' for target
.equ PLAYER,   0x50         # 'P' for Player

player:          .byte 0,0 
box:             .byte 0,0
target:          .byte 0,0

# For restarting the grid
original_player:  .byte 0,0
original_box:     .byte 0,0
original_target:  .byte 0,0 
# the original target one can be considered redundant, I intially made my code thinking I was going to add a moving target enhancement, but I didn't and the code works properly regardless


.text
.globl _start


# TO START THE GAME
# GAME_LOOP IS THE MAIN STUFF
_start:
    jal control_terminal
    jal game_loop
    j exit                 

# ENHANCEMENT 1 CONTROL TERMINAL
control_terminal: # CONTROL TERMINAL TO CHOOSE WHAT OPTION THE USER WANTS
    addi sp, sp, -4             
    sw ra, 0(sp)                 

    li a7, 4                    
    la a0, menu_prompt           
    ecall

    # read user input
    li a7, 5                     
    ecall
    mv t2, a0                    

    # TO CHOOSE WHERE THEY GO 
    li t0, 1
    beq t2, t0, manual_input

    # Compare choice with 2
    li t1, 2
    beq t2, t1, symmetrical_generate_grid

    # Compare choice with 3 (Exit)
    li t3, 3
    beq t2, t3, exit_program

    li a7, 4                     
    la a0, invalid_choice      
    ecall
    # Invalid choice, print invalid message and loop back

    li a0, 10
    li a7, 11
    ecall

    lw ra, 0(sp)                
    addi sp, sp, 4             
    j control_terminal


# IF THYE INPUT 1
# LET THEM CHOOSE GRID WIDHT, HEIGHT AND SEED 
# IF THEY SKIP THE INPUT SEED OPTIONS OTHER WISE SEED IS SET TO DEFAULT AT N*M
manual_input:
    jal User                    
    jal initialize_seed          
    jal init_grid              
    jal generate_player_positions
    jal generate_box_positions
    jal generate_target_positions
    jal check_positions         
    jal place_positions         
    jal print_grid_with_border  

    lw ra, 0(sp)               
    addi sp, sp, 4              
    ret


# JUST MAKES THEIR INPUT INTO HEIGHT AND WIDTH
symmetrical_generate_grid:
    jal symmetrical_generate_grid_size   
    jal initialize_seed          
    jal init_grid                
    jal generate_player_positions
    jal generate_box_positions
    jal generate_target_positions
    jal check_positions         
    jal place_positions         
    jal print_grid_with_border   

    lw ra, 0(sp)               
    addi sp, sp, 4               
    ret

# IF THEY PICK 3 TO EXIT THE PROGRAM
exit_program:

    li a7, 4                    
    la a0, exit_program_msg           
    ecall

    j exit


# ALL THE USER PROMPTS AND MESSAGES ARE HERE
User:
    addi sp, sp, -8             
    sw ra, 0(sp)              
    sw s0, 4(sp)            

width_prompt: # width is N
    li a7, 4                    
    la a0, prompt_width_msg      
    ecall

    li a7, 5                    
    ecall
    la t0, gridsize
    sw a0, 0(t0)                 

    lw t1, 0(t0)                 
    li t6, 3
    bge t6, t1, width_error # Error if width <= 3
    li t6, 49
    bge t1, t6, width_error # Error if width >= 49 

height_prompt: # height is M
    li a7, 4                     
    la a0, prompt_height_msg    
    ecall

    li a7, 5                   
    ecall
    sw a0, 4(t0)                

    lw t2, 4(t0)                
    li t3, 3
    bge t3, t2, height_error # Error if height <= 3


# ENHANCEMENT 2 MANUAL SEED INPUT

seed_option_prompt:
    li a7, 4                    
    la a0, prompt_seed_option_msg
    ecall

    li a7, 5                    
    ecall
    la t0, user_seed_option
    sw a0, 0(t0)              

    lw t1, 0(t0)
    beqz t1, skip_seed_input # If input is 0, skip seed input

    li t2, 1
    beq t1, t2, store_user_seed # If input is 1, proceed to seed input

    # If input is neither 0 nor 1, print a invalid message
    li a7, 4
    la a0, invalid_seed_option_msg
    ecall

    li a0, 10
    li a7, 11
    ecall

    j seed_option_prompt # Retry seed option prompt

# Update the .word of user_seed according what the user inputs
store_user_seed:
    li a7, 4                    
    la a0, prompt_seed_msg
    ecall

    li a7, 5                    
    ecall
    la t0, user_seed
    sw a0, 0(t0)                 

    j end_seed_prompt 

# Skip Seed Input if the user picked 0
skip_seed_input:
    li a7, 4
    la a0, board_string
    ecall

    li a0, 10
    li a7, 11
    ecall

    lw s0, 4(sp)                
    lw ra, 0(sp)              
    addi sp, sp, 8         
    ret

end_seed_prompt:
    li a7, 4
    la a0, board_string
    ecall

    li a0, 10
    li a7, 11
    ecall

    lw s0, 4(sp)                
    lw ra, 0(sp)              
    addi sp, sp, 8         
    ret

# IF THEY ENTER A WIDTH OR HEIGHT LOWER THAN 4 OR GREATER THAN 48, IT JUST PRINTS THE ERROR MESSAGE AND LOOPS BACK TO THE ORIGINAL USER PROMPT
width_error:
    li a0, 10
    li a7, 11
    ecall

    li a7, 4
    la a0, error_width_message
    ecall

    li a0, 10
    li a7, 11
    ecall

    j width_prompt

height_error:
    li a0, 10
    li a7, 11
    ecall
    
    li a7, 4
    la a0, error_height_message
    ecall

    li a0, 10
    li a7, 11
    ecall

    j height_prompt


# SYMMETRICAL GRID SIZE, IT JUST TAKES ANY NYMBER THEY INPUT AND SETS THEM BOTH TO WIDTH AND HEIGHT
symmetrical_generate_grid_size:
    addi sp, sp, -4              
    sw ra, 0(sp)               

    li a7, 4                   
    la a0, prompt_sym_grid_size  
    ecall

    li a7, 5                    
    ecall
    mv t0, a0                  

    li t1, 4
    blt t0, t1, sym_grid_size_error 
    li t1, 49
    bge t0, t1, sym_grid_size_error  

    la t2, gridsize              
    sw t0, 0(t2)             
    sw t0, 4(t2)              

    li a7, 4
    la a0, board_string
    ecall

    # Print newline
    li a0, 10
    li a7, 11
    ecall

    lw ra, 0(sp)               
    addi sp, sp, 4             
    ret

# IF THEY ENTER A NUMBER LOWER THAN 4 or HIGHER THAN 48 FOR OPTION 2 PRINT THE ERROR MESSAGE 
sym_grid_size_error:
    li a0, 10
    li a7, 11
    ecall
    
    li a7, 4
    la a0, error_sym_grid_size
    ecall

    # Print newline
    li a0, 10
    li a7, 11
    ecall

    lw ra, 0(sp)               
    addi sp, sp, 4   
    j symmetrical_generate_grid_size # ask prompt again


# INTIALIZE THE SEED USING (N * M + USER INPUT SEED) OR (N*M + 0)
# It updates the seed given the N*M of the user or N*M + user seed given their choice to input a seed ornot
initialize_seed:
    addi sp, sp, -4             
    sw ra, 0(sp)                 

    la t0, gridsize
    lw t1, 0(t0)                
    lw t2, 4(t0)               

    la t3, user_seed
    lw t4, 0(t3)               

    # temp seed is N * M + USER SEED whaever number they input
    # if they skipped the input seed option, its just N*M + 0
    mul t5, t1, t2   
    add t5, t5, t4              

    la t6, seed
    sw t5, 0(t6)                 

    lw ra, 0(sp)               
    addi sp, sp, 4              
    ret


# THESE NEXT 3 FUNCTIONS TO JUST TO INITIALIZE THE ENTIRE GRID USING N X M DOT ( . ), and they will be overwritten with objects later
init_grid:
    addi sp, sp, -4            
    sw ra, 0(sp)                

    la t0, gridsize
    lw t1, 0(t0)               
    lw t2, 4(t0)                

    mul t3, t1, t2  # NUMBER OF CELLS = N * M

    la t0, grid  # LOAD THE grid SPACE
    li t4, DOT   # '.'

init_loop:
    beqz t3, init_done  # If T3 == 0, initialization is done
    sb t4, 0(t0)  # STORE DOT in the cell
    addi t0, t0, 1  # Move to the next cell
    addi t3, t3, -1  # Decrement cell counter
    j init_loop

init_done:
    lw ra, 0(sp)              
    addi sp, sp, 4            
    ret 


############################################################################################################################################## 
# THESE NEXT 3 FUNCTIONS ARE FOR GENERATING A RANDOM X,Y FOR TARGET PLAYER AND BOX
# USING XORSHIFT 32 ALGORITHM 

 # THE X,Y FORMULAS AFTER JAL rand_xorshift32 TO GENERATE THE NUMBERS THEN CONVERT INTO A DIGIT FOR X,Y ARE PART OF THE XORSHIFT32 ALGORITHM

 # and as for the stack space, it just worked for some reason, even though i didnt even use s0 in these next few functions
 # without them, I would just contanstly get stack pointer errors, and I believe the return address from the stack space fixed it
############################################################################################################################################## 


# THE EQUATIONS ARE PART OF THE XORSHIFT ALGORITHM AS I USED GPT TO HELP ME CONVERT THE C CODE INTO ASSEMBLY
# I WILL CITE IT, HERE AS WELL 
# CITATIONS: LLMS (GPT), https://en.wikipedia.org/wiki/Xorshift
# USED N - 2, M - 2, to subtract the WALL from the grid incase, the random position is in the corner or within the walls
generate_player_positions: 
    addi sp, sp, -8            
    sw ra, 0(sp)                
    sw s0, 4(sp)           

    la t0, gridsize
    lw t1, 0(t0) 
    lw t2, 4(t0) 

    addi t3, t1, -2 # WIDTH = N - 2
    addi t4, t2, -2 # HEIGHT = M - 2

    # Generate random x-coordinate
    jal rand_xorshift32  # Generate random number
    divu t5, a0, t3 # t5 = a0 / t3
    mul t5, t5, t3  # t5 = (a0 / t3) * t3
    sub a0, a0, t5  # a0 = a0 % t3
    addi t5, a0, 1  # x = (a0 % t3) + 1

    # Generate random y-coordinate
    jal rand_xorshift32 # Generate random number
    divu t6, a0, t4 # t6 = a0 / t4
    mul t6, t6, t4  # t6 = (a0 / t4) * t4
    sub a0, a0, t6  # a0 = a0 % t4
    addi t6, a0, 1  # y = (a0 % t4) + 1

    # Store player position
    la t0, player
    sb t5, 0(t0)                
    sb t6, 1(t0)                

    lw s0, 4(sp)                
    lw ra, 0(sp)                
    addi sp, sp, 8              
    ret

# THE EQUATIONS ARE PART OF THE XORSHIFT ALGORITHM AS I USED GPT TO HELP ME CONVERT THE C CODE INTO ASSEMBLY
# I WILL CITE IT, HERE AS WELL 
# CITATIONS: LLMS (GPT), https://en.wikipedia.org/wiki/Xorshift
# USED N - 2, M - 2, to subtract the WALL from the grid incase, the random position is in the corner or within the walls
generate_box_positions: 
    addi sp, sp, -8            
    sw ra, 0(sp)                
    sw s0, 4(sp)                 

    la t0, gridsize
    lw t1, 0(t0)                
    lw t2, 4(t0)                 

    addi t3, t1, -2 # WIDTH max = N - 2
    addi t4, t2, -2 # HEIGHT max = M - 2

    jal rand_xorshift32 # Generate random number
    divu t5, a0, t3 # t5 = a0 / t3
    mul t5, t5, t3  # t5 = (a0 / t3) * t3
    sub a0, a0, t5  # a0 = a0 % t3
    addi t5, a0, 1  # x = (a0 % t3) + 1

    # Generate random y-coordinate
    jal rand_xorshift32  # Generate random number
    divu t6, a0, t4 # t6 = a0 / t4
    mul t6, t6, t4 # t6 = (a0 / t4) * t4
    sub a0, a0, t6 # a0 = a0 % t4
    addi t6, a0, 1 # y = (a0 % t4) + 1

    # Store box position
    la t0, box
    sb t5, 0(t0)                 
    sb t6, 1(t0)              

    lw s0, 4(sp)               
    lw ra, 0(sp)                
    addi sp, sp, 8               
    ret

# THE EQUATIONS ARE PART OF THE XORSHIFT ALGORITHM AS I USED GPT TO HELP ME CONVERT THE C CODE INTO ASSEMBLY
# I WILL CITE IT, HERE AS WELL 
# CITATIONS: LLMS (GPT), https://en.wikipedia.org/wiki/Xorshift
# USED N - 2, M - 2, to subtract the WALL from the grid incase, the random position is in the corner or within the walls
generate_target_positions:  
    addi sp, sp, -8             
    sw ra, 0(sp)               
    sw s0, 4(sp)              

    la t0, gridsize
    lw t1, 0(t0)                
    lw t2, 4(t0)               

    addi t3, t1, -2 # WIDTH max = N - 2
    addi t4, t2, -2 # HEIGHT max = M - 2

    # Generate random x-coordinate
    jal rand_xorshift32 # Generate random number
    divu t5, a0, t3 # t5 = a0 / t3
    mul t5, t5, t3 # t5 = (a0 / t3) * t3
    sub a0, a0, t5 # a0 = a0 % t3
    addi t5, a0, 1 # x = (a0 % t3) + 1

    # Generate random y-coordinate
    jal rand_xorshift32 # Generate random number
    divu t6, a0, t4 # t6 = a0 / t4
    mul t6, t6, t4 # t6 = (a0 / t4) * t4
    sub a0, a0, t6 # a0 = a0 % t4
    addi t6, a0, 1 # y = (a0 % t4) + 1

    # Store target position
    la t0, target
    sb t5, 0(t0)                
    sb t6, 1(t0)              

    lw s0, 4(sp)               
    lw ra, 0(sp)                 
    addi sp, sp, 8             
    ret

# Check for overlapping positions among player, box, and target
check_positions:
    addi sp, sp, -16
    sw ra, 0(sp)
    sw s0, 4(sp)
    sw s1, 8(sp)
    sw s2, 12(sp)

check_overlap_loop: # Loop to check for each overlapping position
    # PLAYER Position
    la t0, player
    lbu t3, 0(t0)     
    lbu t4, 1(t0)      
    mul t5, t4, t1     
    add s0, t5, t3    

    # BOX Position
    la t0, box
    lbu t3, 0(t0)      
    lbu t4, 1(t0)      
    mul t5, t4, t1      
    add s1, t5, t3      

    # TARGET Position
    la t0, target
    lbu t3, 0(t0)      
    lbu t4, 1(t0)      
    mul t5, t4, t1      
    add s2, t5, t3      

    # Check if player overlaps with box
    beq s0, s1, generate_player

    # Check if player overlaps with target
    beq s0, s2, generate_box

    # Check if box overlaps with target
    beq s1, s2, generate_target

    j end_check_positions # OTHERWISE, THEY HAVE BEEN GENERATED CORRECTLY


# THIS IS TO GENERATE NEW POSITIONS IF THEY OVERLAPPED BEFORE
# IF THE NEEDED PLAYER, BOX, OR TARGET POSITION WERE GENERATED CORRECTLY WITHOUT OVERLAPPING, END THE LOOP AND UPDATE THEIR X,Y CORDS
# THEN JUMP BACK TO CHECK FOR OVERLAP
generate_player:
    jal generate_player_positions      
    j check_overlap_loop              

generate_box:
    jal generate_box_positions           
    j check_overlap_loop                  

generate_target:
    jal generate_target_positions         
    j check_overlap_loop                 


# STORE THE CURRENT GENERATED X,Y IN 6 PLACES, PLAYER BOX, OR TARGET, AND ORGINNAL BOX, ORIGINAL PLAYER, ORIGINAL TARGET
# ORIGINAL POSITIONS FOR THE RESTART FEATURE LATER IN THE CODE
end_check_positions:
    la t0, player
    lbu t1, 0(t0)
    lbu t2, 1(t0)
    la t3, original_player
    sb t1, 0(t3)
    sb t2, 1(t3)

    la t0, box
    lbu t1, 0(t0)
    lbu t2, 1(t0)
    la t3, original_box
    sb t1, 0(t3)
    sb t2, 1(t3)

    la t0, target
    lbu t1, 0(t0)
    lbu t2, 1(t0)
    la t3, original_target
    sb t1, 0(t3)
    sb t2, 1(t3)

    lw s2, 12(sp)                       
    lw s1, 8(sp)                      
    lw s0, 4(sp)                        
    lw ra, 0(sp)                      
    addi sp, sp, 16                   
    ret                              


# SINCE ALL POSITIONS HAVE BEEN CORRECTLY GENERATED
# ALL GRID CELLS HAVE BEEN INTIALIZED
# PLACE THE OBJECTS ON THE BOARD, BY CALCULATING THEIR TARGET INDEX OR GRID[OBJECT INDEX] THEN STORE IT ON THE GRID
# USING THE FORMULA [LOCATION ON GRID = y * WIDHT (N) + x]
place_positions:
    addi sp, sp, -16                
    sw ra, 0(sp)                
    sw s0, 4(sp)                  
    sw s1, 8(sp)                 
    sw s2, 12(sp)             

    # Load N, M
    la t0, gridsize
    lw t1, 0(t0)                    
    lw t2, 4(t0)                    
    la t6, grid                     

    # Place PLAYER 
    la t0, player
    lbu t3, 0(t0)                   
    lbu t4, 1(t0)                   
    mul t5, t4, t1                  
    add t5, t5, t3                  
    add t5, t6, t5                  
    li t4, PLAYER                   
    sb t4, 0(t5)                    

    # Place BOX 
    la t0, box
    lbu t3, 0(t0)                   
    lbu t4, 1(t0)                   
    mul t5, t4, t1                  
    add t5, t5, t3                  
    add t5, t6, t5                  
    li t4, BOX                      
    sb t4, 0(t5)                    

    # Place TARGET
    la t0, target
    lbu t3, 0(t0)                   
    lbu t4, 1(t0)                   
    mul t5, t4, t1                  
    add t5, t5, t3                  
    add t5, t6, t5                  
    li t4, TARGET                   
    sb t4, 0(t5)                    

    lw s2, 12(sp)                   
    lw s1, 8(sp)                    
    lw s0, 4(sp)                    
    lw ra, 0(sp)                    
    addi sp, sp, 16                 
    ret



# PRINT GRID WITH BORDER, ITS FOR PRINTING THE GRID, WITH THE BORDER OF WALLS # AROUND THE NxM GRID
# IT WILL PRINT THE ENTIRE GRID WITH CELLS (.) THEN ADD A OUTLINE OR A FENCE OF WALLS OR #, (i.e 4x4 grid OF 16 CELLS will have 20 WALLS of # around it)
print_grid_with_border:
    addi sp, sp, -4
    sw ra, 0(sp)

    jal print_border

    la t0, gridsize
    lw t1, 0(t0)
    lw t2, 4(t0)

    la t3, grid

print_row_with_border:
    beqz t2, print_bottom_border

    li a0, BORDER 
    li a7, 11
    ecall

    li a0, SPACE
    li a7, 11
    ecall

    li t4, 0

print_cell_with_border:
    blt t4, t1, print_cell
    j after_row

print_cell:
    lb t5, 0(t3)
    mv a0, t5
    li a7, 11
    ecall

    li a0, SPACE
    li a7, 11
    ecall

    addi t3, t3, 1
    addi t4, t4, 1
    j print_cell_with_border

after_row:
    li a0, BORDER
    li a7, 11
    ecall

    li a0, SPACE
    li a7, 11
    ecall

    li a0, 10
    li a7, 11
    ecall

    addi t2, t2, -1
    j print_row_with_border

print_bottom_border:
    jal print_border

    lw ra, 0(sp)
    addi sp, sp, 4
    ret

print_border:
    addi sp, sp, -4
    sw ra, 0(sp)

    la t0, gridsize
    lw t1, 0(t0)
    addi t1, t1, 2
    li t3, 0

border_loop:
    blt t3, t1, print_wall
    j border_done

print_wall:
    li a0, BORDER
    li a7, 11
    ecall

    li a0, SPACE
    li a7, 11
    ecall

    addi t3, t3, 1
    j border_loop

border_done:
    li a0, 10
    li a7, 11
    ecall

    lw ra, 0(sp)
    addi sp, sp, 4
    ret


# MAIN GAME LOOP OF THE PROGRAM
# ESSENTIALLY ASKING WHERE TO GO -> UPDATE POSITIONS -> PRINT GRID -> UPDATE MOVE COUNTER -> REPEAT UNTIL WIN
game_loop:
    jal move_option
    beqz a0, skip_print # If a0 == 0 (invalid move), skip printing grid
    jal place_positions
    jal print_grid_with_border
    jal print_move_count
skip_print:
    jal check_win
    j game_loop


# CHECK WHETER THE BOX X,Y CORDS ARE THE SAME AS THE TARGET X,Y CORDS
check_win:
    addi sp, sp, -4         
    sw ra, 0(sp)            

    # Load box cords
    la t0, box             
    lbu t1, 0(t0)  # x   
    lbu t2, 1(t0)  # y       

    # Load target cords
    la t3, target      
    lbu t4, 0(t3)  # x       
    lbu t5, 1(t3)  # y        

    # x cords
    bne t1, t4, not_won # If box_x != target_x, branch to not_won

    # y cords
    bne t2, t5, not_won # If box_y != target_y, branch to not_won

    # If both coordinates are equal, print victory message and exit
    li a7, 4                 
    la a0, victory_message  
    ecall

    j exit_program # exit program
              
not_won: # Havent won the game so return to game loop
    lw ra, 0(sp)             
    addi sp, sp, 4           
    ret     


# THE MOVE OPTION TERMINAL BASICALLY TO UPDATE THE PLAYER,BOX POSITION CORRECTLY BASED ON THE USER INPUTS
move_option:
    addi sp, sp, -8
    sw ra, 0(sp)
    sw s0, 4(sp)

    li s0, 0 # S0 TO CHECK FOR VALID MOVE

    li a0, 10
    li a7, 11
    ecall
    li a0, 10
    li a7, 11
    ecall

    li a7, 4
    la a0, move_prompt_msg
    ecall

    li a7, 12
    ecall
    mv t0, a0
    li a0, 10
    li a7, 11
    ecall

    # Compare input character with valid moves
    li t1, 'W'
    beq t0, t1, call_move_up

    li t1, 'A'
    beq t0, t1, call_move_left

    li t1, 'S'
    beq t0, t1, call_move_down

    li t1, 'D'
    beq t0, t1, call_move_right

    li t1, 'R'
    beq t0, t1, call_reset_grid

    li t1, 'E'
    beq t0, t1, user_exits 

    # If input doesn't match any valid move, handle invalid move
    j invalid_move_option  # Jump to invalid_move_option


# A CENTRAL HUB OF CODE FOR EACH DIRECTION AND ADDITIONAL OPTIONS LIKE RESETTING THE GRID OR EXITING THE GAME
# EACH CALL MOVE_DIRECTION, HAS THE CODE IMPLEMENTED TO CHECK FOR VALID MOVES, UPDATING X,Y CORDS, AND SUCESSFULLY DISPLAYING IT ON THE GRID

user_exits:
    lw s0, 4(sp)               
    lw ra, 0(sp)               
    addi sp, sp, 8             

    j exit_program

call_move_up:
    li s0, 1 
    jal move_up
    jal increment_move_count

    j move_option_end

call_move_down:
    li s0, 1 
    jal move_down
    jal increment_move_count
  
    j move_option_end

call_move_left:
    li s0, 1 
    jal move_left
    jal increment_move_count

    j move_option_end

call_move_right:
    li s0, 1  
    jal move_right
    jal increment_move_count

    j move_option_end

call_reset_grid:
    li s0, 1  # Valid move (restarting the game)
    jal reset_grid

    j move_option_end


# PRINT THE INVALID MESSAGE IF THEY ENTER A LETTER LIKE Z, W, OR A DIGIT THEN REPROMPT
invalid_move_option:
    li a0, 10
    li a7, 11
    ecall

    li a7, 4
    la a0, invalid_choice_msg
    ecall

    li a0, 10
    li a7, 11
    ecall

    j move_option_end
    

move_option_end: # AFTER THE MOVE HAS ENDED, JUMP BACK TO MOVE_OPTION

    mv a0, s0                  
    lw s0, 4(sp)
    lw ra, 0(sp)
    addi sp, sp, 8
    ret


# LOAD THE ORIGINAL PLAYER,BOX,TARGET X,Y CORDS AGAIN THEN OVERWRITE THEM WITH THE NEW ONES
# THEN JUST USE CLEAR GRID TO REMOVE ALL THE OBJECTS ON THE GRID, THEN GO TO PLACE POSITIONS TO RESET TO ORIGINAL POSITIONS
reset_grid:
    addi sp, sp, -4
    sw ra, 0(sp)

    la t0, original_player
    lbu t1, 0(t0)
    lbu t2, 1(t0)
    la t3, player
    sb t1, 0(t3)
    sb t2, 1(t3)

    la t0, original_box
    lbu t1, 0(t0)
    lbu t2, 1(t0)
    la t3, box
    sb t1, 0(t3)
    sb t2, 1(t3)

    la t0, original_target
    lbu t1, 0(t0)
    lbu t2, 1(t0)
    la t3, target
    sb t1, 0(t3)
    sb t2, 1(t3)

    # RESET NUMBER OF MVOES TO 0
	la t0, number_of_moves      
    li t1, 0                   
    sw t1, 0(t0)                

    jal clear_grid # CLAER THE GRID BY RESETTING EVERYTING TO A DOT OR (.)  
    jal place_positions # THEN PLACE THE ORIGINAL POSITIONS OF PLAYER, BOX, AND TARGET ON THE GRID

	
	li a0, 10                       
    li a7, 11                       
    ecall
    li a0, 10                        
    li a7, 11                      
    ecall

    lw ra, 0(sp)
    addi sp, sp, 4
    ret

# This function clears the game grid by setting all cells to DOT
clear_grid:
    addi sp, sp, -4          
    sw ra, 0(sp)             

    la t0, gridsize
    lw t1, 0(t0)             
    lw t2, 4(t0)             
    mul t3, t1, t2           

    la t4, grid              
    li t5, DOT               

# Small loop to run though all NxM cells then decrement the cell count by 1
clear_loop:
    beqz t3, clear_done  # check if NxM == 0, if so the grid has been cleared from P, B, $    
    sb t5, 0(t4)             
    addi t4, t4, 1           
    addi t3, t3, -1          
    j clear_loop

clear_done:
    lw ra, 0(sp)             
    addi sp, sp, 4           
    ret  




# FOR ALL THE MOVE FUNCTIONS AND THIER ERROR FUNCTIONS
############################################################################################################################################## 
# THESE ARE THE MOVEMENT FUNCTIONS TO MOVE BOX AND PLAYER AROUND, BASED ON THE USER INPUT OF WASD
# I JUST ALLOCATED A TON OF STACK SPACE IN CASE I NEED TO USE MORE
# IT MAINLY USES THE STACK REGISTERS S0-S4 TO CALCULATE BOX, PLAYER ADDRESS AND THEIR ADDRESS FOR EACH DIRECTION
# WHICH CAN BE FOUND LATER IN THE CODE
# ALSO THE ERROR MESSAGES PRINTING " THERE IS A WALL BLOCKING YOUR CURRENT " WILL PRINT IF THE BOX IS BEING PUSHED INTO A WALL OR A THE PLAYER P IS TRYING TO MOVE INTO A WALL
# MOST OF THESE FUNCTIONS ARE IDENTICAL TO EACH BESIDES A VERY SMALL VARIATION IN THE CODE FOR THEIR CORDINATE CHANGE
############################################################################################################################################## 
############################################################################################################################################################## 
# these next functions use the fomula A = y*width + x (widht = N) then A = grid + A which gives the address for each position with a variation in the x,y cord
# (X - 1) IF GOING LEFT
# (X + 1) IF GOING RIGHT
# (Y + 1) IF GOING DOWN
# (Y - 1) IF GOING UP
##############################################################################################################################################################

move_left:
    addi sp, sp, -24
    sw ra, 0(sp)
    sw s0, 4(sp)
    sw s1, 8(sp)
    sw s2, 12(sp)
    sw s3, 16(sp)
    sw s4, 20(sp)

    jal player_address
    mv s0, a0
	
    jal box_address
    mv s1, a0

    jal box_address_left
    mv s2, a0

    jal player_address_left
    mv s3, a0

    li t0, DOT
    sb t0, 0(s0)

    la t1, player
    lbu t2, 0(t1)

    # Target Coordinates (x - 1, y) for left
    addi t4, t2, -1  

    # Check target_x >= 1 (0 IS THE BORDER)
    li t2, 0
    blt t4, t2, invalid_move_left  #
    beq s3, s1, move_box_left # IF PLAYER LEFT = BOX, THEN GO TO MOVE THE BOX TO THE LEFT

    la t5, gridsize
    lw t5, 0(t5)  

    # Calculate Target Index: y * width + (x - 1)
    mul t6, t3, t5 
    add t6, t6, t4 

    la t5, grid
    add t6, t6, t5  
	
    li t2, PLAYER
    sb t2, 0(t6)  
    sb t4, 0(t1) 

    li a0, 10
    li a7, 11
    ecall

    lw s4, 20(sp)
    lw s3, 16(sp)
    lw s2, 12(sp)
    lw s1, 8(sp)
    lw s0, 4(sp)
    lw ra, 0(sp)
    addi sp, sp, 24
    ret

invalid_move_left:
    li a0, 10
    li a7, 11
    ecall
    li a0, 10
    li a7, 11
    ecall
    li a7, 4
    la a0, invalid_move_msg
    ecall

    li a0, 10
    li a7, 11
    ecall

    lw s4, 20(sp)
    lw s3, 16(sp)
    lw s2, 12(sp)
    lw s1, 8(sp)
    lw s0, 4(sp)
    lw ra, 0(sp)
    addi sp, sp, 24
    ret


move_box_left:
    la t6, box
    lbu s4, 0(t6)
    li t6, 0
    beq s4, t6, invalid_move_left # check if box left = wall

    li t0, DOT
    sb t0, 0(s1)

    # Update Box's X Coordinate (x = x - 1)
    li t0, BOX
    sb t0, 0(s2)

    la t1, box
    lbu t2, 0(t1)
    addi t2, t2, -1
    sb t2, 0(t1)

    # Update Player's X Coordinate (x = x - 1)
    li t0, PLAYER
    sb t0, 0(s3)

    la t4, player
    lbu t5, 0(t4)
    addi t5, t5, -1
    sb t5, 0(t4)

    lw s4, 20(sp)
    lw s3, 16(sp)
    lw s2, 12(sp)
    lw s1, 8(sp)
    lw s0, 4(sp)
    lw ra, 0(sp)
    addi sp, sp, 24
    ret


move_right:
    addi sp, sp, -24
    sw ra, 0(sp)
    sw s0, 4(sp)
    sw s1, 8(sp)
    sw s2, 12(sp)
    sw s3, 16(sp)
    sw s4, 20(sp)

    jal player_address
    mv s0, a0

    jal box_address
    mv s1, a0

    jal box_address_right
    mv s2, a0

    jal player_address_right
    mv s3, a0

    li t0, DOT
    sb t0, 0(s0)

    la t1, player
    lbu t2, 0(t1)
    lbu t3, 1(t1)

    # Target Coordinates (x + 1, y)
    addi t4, t2, 1

    la t5, gridsize
    lw t5, 0(t5)

    # Check target_x < N (N IS THE BORDER)
    bge t4, t5, invalid_move_right

    beq s3, s1, move_box_right # IF PLAYER RIGHT = BOX, THEN GO TO MOVE THE BOX TO THE RIGHT

    # Calculate Target Index: y * width + (x + 1)
    mul t6, t3, t5
    add t6, t6, t4

    la t5, grid
    add t6, t6, t5

    li t2, PLAYER
    sb t2, 0(t6)
    sb t4, 0(t1)

    li a0, 10
    li a7, 11
    ecall

    lw s4, 20(sp)
    lw s3, 16(sp)
    lw s2, 12(sp)
    lw s1, 8(sp)
    lw s0, 4(sp)
    lw ra, 0(sp)
    addi sp, sp, 24
    ret

invalid_move_right:
    li a0, 10
    li a7, 11
    ecall
    li a0, 10
    li a7, 11
    ecall
    li a7, 4
    la a0, invalid_move_msg
    ecall

    li a0, 10
    li a7, 11
    ecall

    lw s4, 20(sp)
    lw s3, 16(sp)
    lw s2, 12(sp)
    lw s1, 8(sp)
    lw s0, 4(sp)
    lw ra, 0(sp)
    addi sp, sp, 24
    ret

move_box_right:
    la t6, box
    lbu s4, 0(t6)
    la t5, gridsize
    lw t5, 0(t5)
    addi t6, t5, -1
    beq s4, t6, invalid_move_right # check if box right = WALL

    li t0, DOT
    sb t0, 0(s1)

    li t0, BOX
    sb t0, 0(s2)

    # Update Box's X Coordinate (x = x + 1)
    la t1, box
    lbu t2, 0(t1)
    addi t2, t2, 1
    sb t2, 0(t1)

    li t0, PLAYER
    sb t0, 0(s3)

    # Update Players's X Coordinate (x = x + 1)
    la t4, player
    lbu t5, 0(t4)
    addi t5, t5, 1
    sb t5, 0(t4)

    lw s4, 20(sp)
    lw s3, 16(sp)
    lw s2, 12(sp)
    lw s1, 8(sp)
    lw s0, 4(sp)
    lw ra, 0(sp)
    addi sp, sp, 24
    ret


move_up:
    addi sp, sp, -24
    sw ra, 0(sp)
    sw s0, 4(sp)
    sw s1, 8(sp)
    sw s2, 12(sp)
    sw s3, 16(sp)
    sw s4, 20(sp)

    jal player_address
    mv s0, a0

    jal box_address
    mv s1, a0

    jal box_address_up
    mv s2, a0

    jal player_address_up
    mv s3, a0

    li t0, DOT
    sb t0, 0(s0)

    la t1, player
    lbu t2, 1(t1)
    lbu t3, 0(t1)

    # Target Coordinates (x, y - 1)
    addi t4, t2, -1

    # Check target_y >= 0 top BORDER
    li t5, 0
    blt t4, t5, invalid_move_up

    beq s3, s1, move_box_up

    la t5, gridsize
    lw t5, 0(t5)

    # Calculate Target Index: (y - 1) * width + x
    mul t6, t4, t5
    add t6, t6, t3

    la t5, grid
    add t6, t6, t5

    li t2, PLAYER
    sb t2, 0(t6)
    sb t4, 1(t1)

    li a0, 10
    li a7, 11
    ecall

    lw s4, 20(sp)
    lw s3, 16(sp)
    lw s2, 12(sp)
    lw s1, 8(sp)
    lw s0, 4(sp)
    lw ra, 0(sp)
    addi sp, sp, 24
    ret

invalid_move_up:
    li a0, 10
    li a7, 11
    ecall
    li a0, 10
    li a7, 11
    ecall
    
    li a7, 4
    la a0, invalid_move_msg
    ecall

    li a0, 10
    li a7, 11
    ecall

    lw s4, 20(sp)
    lw s3, 16(sp)
    lw s2, 12(sp)
    lw s1, 8(sp)
    lw s0, 4(sp)
    lw ra, 0(sp)
    addi sp, sp, 24
    ret

move_box_up:
    la t6, box
    lbu s4, 1(t6)
    li t5, 0
    beq s4, t5, invalid_move_up

    li t0, DOT
    sb t0, 0(s1)

    li t0, BOX
    sb t0, 0(s2)
   
    # Update Box's Y Coordinate (y = y - 1)
    la t1, box
    lbu t2, 1(t1)
    addi t2, t2, -1
    sb t2, 1(t1)

    li t0, PLAYER
    sb t0, 0(s3)

    # Update Player's Y Coordinate (y = y - 1)
    la t4, player
    lbu t5, 1(t4)
    addi t5, t5, -1
    sb t5, 1(t4)

    lw s4, 20(sp)
    lw s3, 16(sp)
    lw s2, 12(sp)
    lw s1, 8(sp)
    lw s0, 4(sp)
    lw ra, 0(sp)
    addi sp, sp, 24
    ret

move_down:
    addi sp, sp, -24
    sw ra, 0(sp)
    sw s0, 4(sp)
    sw s1, 8(sp)
    sw s2, 12(sp)
    sw s3, 16(sp)
    sw s4, 20(sp)

    jal player_address
    mv s0, a0

    jal box_address
    mv s1, a0

    jal box_address_down
    mv s2, a0

    jal player_address_down
    mv s3, a0

    li t0, DOT
    sb t0, 0(s0)

    la t1, player
    lbu t2, 1(t1)         
    lbu t3, 0(t1)         

    # Target Coordinates (x, y + 1)
    addi t4, t2, 1

    la t5, gridsize
    lw t5, 4(t5)

    # Check target_y < M (bottom BORDER M)
    bge t4, t5, invalid_move_down

    beq s3, s1, move_box_down # if player down = box

    la t0, gridsize
    lw t0, 0(t0)
    mul t6, t4, t0    
    # Calculate Target Index: (y + 1) * width + x
    add t6, t6, t3

    la t5, grid
    add t6, t6, t5
    li t2, PLAYER
    sb t2, 0(t6)
    sb t4, 1(t1)        

    li a0, 10
    li a7, 11
    ecall

    lw s4, 20(sp)
    lw s3, 16(sp)
    lw s2, 12(sp)
    lw s1, 8(sp)
    lw s0, 4(sp)
    lw ra, 0(sp)
    addi sp, sp, 24
    ret

invalid_move_down:
    li a0, 10
    li a7, 11
    ecall
    li a0, 10
    li a7, 11
    ecall

    li a7, 4
    la a0, invalid_move_msg
    ecall

    li a0, 10
    li a7, 11
    ecall

    lw s4, 20(sp)
    lw s3, 16(sp)
    lw s2, 12(sp)
    lw s1, 8(sp)
    lw s0, 4(sp)
    lw ra, 0(sp)
    addi sp, sp, 24
    ret

move_box_down:
    la t6, box
    lbu s4, 1(t6)         
    la t5, gridsize
    lw t5, 4(t5)        
    addi t0, t5, -1     
    beq s4, t0, invalid_move_down

    li t0, DOT
    sb t0, 0(s1)

    li t0, BOX
    sb t0, 0(s2)

    # Update Box's Y Coordinate (y = y + 1)
    la t1, box
    lbu t2, 1(t1)
    addi t2, t2, 1
    sb t2, 1(t1)

    li t0, PLAYER
    sb t0, 0(s3)

    # Update Player's Y Coordinate (y = y + 1)
    la t4, player
    lbu t2, 1(t4)
    addi t2, t2, 1
    sb t2, 1(t4)

    lw s4, 20(sp)
    lw s3, 16(sp)
    lw s2, 12(sp)
    lw s1, 8(sp)
    lw s0, 4(sp)
    lw ra, 0(sp)
    addi sp, sp, 24
    ret

player_address:
    # Calculate the player's position in the grid
    la t0, player
    lbu t1, 0(t0)
    lbu t2, 1(t0)

    la t3, gridsize
    lw t4, 0(t3)

    mul t5, t2, t4
    add t5, t5, t1

    la t6, grid
    add t5, t5, t6

    mv a0, t5
    ret

box_address:
    # Calculate the box's position in the grid
    la t0, box
    lbu t1, 0(t0)
    lbu t2, 1(t0)

    la t3, gridsize
    lw t4, 0(t3)

    mul t5, t2, t4
    add t5, t5, t1

    la t6, grid
    add t5, t5, t6

    mv a0, t5
    ret


############################################################################################################################################################## 
# these next functions use the fomula A = y*width + x (widht = N) then A = grid + A which gives the address for each position with a variation in the x,y cord
# (X - 1) IF GOING LEFT
# (X + 1) IF GOING RIGHT
# (Y + 1) IF GOING DOWN
# (Y - 1) IF GOING UP
##############################################################################################################################################################

# y - 1 in the formula
player_address_up:
    # Calculate the player's position one cell above
    la t0, player
    lbu t1, 0(t0)
    lbu t2, 1(t0)

    la t3, gridsize
    lw t4, 0(t3)

    addi t5, t2, -1
    mul t6, t5, t4
    add t6, t6, t1

    la t0, grid
    add a0, t0, t6
    ret

# y + 1 in the formula
player_address_down:
    # Calculate the player's position one cell below
    la t0, player
    lbu t1, 0(t0)
    lbu t2, 1(t0)

    la t3, gridsize
    lw t4, 0(t3)

    addi t5, t2, 1
    mul t6, t5, t4
    add t6, t6, t1

    la t0, grid
    add a0, t0, t6
    ret

# x - 1 in the formula
player_address_left:
    # Calculate the player's position one cell to the left
    la t0, player
    lbu t1, 0(t0)
    lbu t2, 1(t0)

    la t3, gridsize
    lw t4, 0(t3)

    addi t5, t1, -1
    mul t6, t2, t4
    add t6, t6, t5

    la t0, grid
    add a0, t0, t6
    ret

# x + 1 in the formula
player_address_right:
    # Calculate the player's position one cell to the right
    la t0, player
    lbu t1, 0(t0)
    lbu t2, 1(t0)

    la t3, gridsize
    lw t4, 0(t3)

    addi t5, t1, 1
    mul t6, t2, t4
    add t6, t6, t5

    la t0, grid
    add a0, t0, t6
    ret

# y -1 in the formula
box_address_up:
    # Calculate the box's position one cell above
    la t0, box
    lbu t1, 0(t0)
    lbu t2, 1(t0)

    la t3, gridsize
    lw t4, 0(t3)

    addi t5, t2, -1
    mul t6, t5, t4
    add t6, t6, t1

    la t0, grid
    add a0, t0, t6
    ret

# y + 1 in the formula
box_address_down:
    # Calculate the box's position one cell below
    la t0, box
    lbu t1, 0(t0)
    lbu t2, 1(t0)

    la t3, gridsize
    lw t4, 0(t3)

    addi t5, t2, 1
    mul t6, t5, t4
    add t6, t6, t1

    la t0, grid
    add a0, t0, t6
    ret

# x - 1 in the formula
box_address_left:
    # Calculate the box's position one cell to the left
    la t0, box
    lbu t1, 0(t0)
    lbu t2, 1(t0)

    la t3, gridsize
    lw t4, 0(t3)

    addi t5, t1, -1
    mul t6, t2, t4
    add t6, t6, t5

    la t0, grid
    add a0, t0, t6
    ret

# x + 1 in the formula
box_address_right: 
    # Calculate the box's position one cell to the right
    la t0, box
    lbu t1, 0(t0)
    lbu t2, 1(t0)

    la t3, gridsize
    lw t4, 0(t3)

    addi t5, t1, 1
    mul t6, t2, t4
    add t6, t6, t5

    la t0, grid
    add a0, t0, t6
    ret                     
 

# ENHANCEMENT: MOVE COUUNTER 
# THIS IS FOR INCREMENTING THE COUNT BY 1 EACH TIME THEY USE W A S D R, 
increment_move_count:
    addi sp, sp, -4
    sw ra, 0(sp)
    
    la t0, number_of_moves      
    lw t1, 0(t0)                  
    addi t1, t1, 1               
    sw t1, 0(t0)                 
    
    lw ra, 0(sp)                 
    addi sp, sp, 4               
    ret   
############################################################################################################################################## 
# I wrote function `print_move_count` with the help of ChatGPT. 
# I initially struggled with how to convert a number to a dynamically updating string that can be printed. 

# Basically helped me write some of the code to convert the .word value into a readable number after every move, I was stuck on this part for way too long, many times getting a reversed number or incorrect value
# At one point I gave in and used LLMs to help me figure this stuff out
# so I asked LLMs (GPT) for help, which fixed it, CHATGPT pretty much rewrote chunks of the code, so I'm citing the use of LLMs just in case
# Some of the code was written by me, but the logic used within the code was rewwrote by ChatGPT, especially with the int_buffer code

# CITATIONS: LLMS (CHATGPT)
############################################################################################################################################## 

   

# THESE NEXT FEW FUNCTIONS CONVERT THE ADDRESS OF NUMBER OF MOVES: .word into a readable number then the move_counter_msg displays the number after each move
# CITATIONS: LLMS (CHATGPT)
print_move_count:
    addi sp, sp, -4
    sw ra, 0(sp)
    
    la t0, number_of_moves
    lw t1, 0(t0)
    
    li a7, 4
    la a0, move_counter_msg
    ecall
    
    mv a0, t1
    jal print_integer
    
    li a0, 10
    li a7, 11
    ecall
    
    lw ra, 0(sp)
    addi sp, sp, 4
    ret

# CITATIONS: LLMS (CHATGPT)
print_integer:
    addi sp, sp, -8
    sw ra, 0(sp)
    sw s0, 4(sp)
    
    li s0, 0
    la t1, int_buffer 
    addi t1, t1, 10
    sb zero, 0(t1) 
    
    li t6, 10

# CITATIONS: LLMS (CHATGPT)
convert_loop:
    beqz a0, convert_done
    rem a1, a0, t6
    addi a1, a1, '0'
    addi t1, t1, -1
    sb a1, 0(t1)
    div a0, a0, t6
    j convert_loop
    
# CITATIONS: LLMS (CHATGPT)
convert_done:
    la t3, int_buffer
    addi t2, t3, 10
    beq t1, t2, print_zero
    
    li a7, 4
    mv a0, t1
    ecall
    
    j print_end

print_zero:
    li a0, '0'
    li a7, 11
    ecall

print_end:
    lw s0, 4(sp)
    lw ra, 0(sp)
    addi sp, sp, 8
    ret


############################################################################################################################################## 
# XORShift32: Pseudorandom Number Generator
# Author: George Marsaglia
# Algorithm Reference: XORSHIFT32
# https://en.wikipedia.org/wiki/Xorshift
# CITATIONS: LLMS (CHATGPT) (Also explained in my additional pdf, why I used it)
#   To help convert the C code into assembly (not the best at C)

rand_xorshift32:
    addi sp, sp, -8            
    sw ra, 0(sp)                  
    sw s0, 4(sp)             

    la t0, seed                     
    lw t1, 0(t0) # Load current Xorshift32 seed into t1

    # Xorshift32 algorithm steps
    sll t2, t1, 13  # t2 = t1 << 13
    xor t1, t1, t2  # t1 ^= t2

    srli t2, t1, 17 # t2 = t1 >> 17
    xor t1, t1, t2 # t1 ^= t2

    sll t2, t1, 5  # t2 = t1 << 5
    xor t1, t1, t2 # t1 ^= t2

    # Update Xorshift32 seed
    sw t1, 0(t0) # Store updated Xorshift32 seed back

    # Return the random number
    mv a0, t1  # Move the updated seed to a0 as the random number
    #  this a0 number will be added to N * M + a0 to create the default seed
    lw s0, 4(sp)                    
    lw ra, 0(sp)                     
    addi sp, sp, 8                   
    ret
############################################################################################################################################## 

exit:
    li a7, 10                      
    ecall
