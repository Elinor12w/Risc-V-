# Elinor Davidov -215028762
# ex 3 smart calc
.data
newline: .asciiz "\n"
promot_text: .asciz ">> "
result_text:.asciz "RESULT:  "
print_error_text:.asciz "error input! \n"
.text
j main

.globl check_operator
 check_operator:
    li a4, '+'
    beq a2,a4,adding 
    li a4, '^'
    beq a2,a4,exponnent
    li a4, '*'
    beq a2,a4,mulling
    li a4, '@'
    beq a2,a4,print_end
    li a4, '='
    beq a2,a4,result
    j print_error
    
 adding:
      jal ra,myadd
      j next
      				
      				 
 myadd:
        
      li s0, 0  
     # s0=a1+a3
     add s0,a1,a3
    ret

     
 exponnent:
      jal ra,myexponnent
      j next
      
 myexponnent:
     #if the expo <0 ,return 0
      blt a1, zero, ret_0 
   
     #if the expo is 0 ,return 1
      beq a3,zero,ret_1 
      
      #restarts temps
      li t0,0 #restart t0=0
      mv t4,a3 #t4=a3=expo
      addi t4,t4,-1  #t1=t1-1
      mv s1,a1   #s1=a1
      
       addi sp,sp,-8 
       sw ra,0(sp) #keep the value ra  in the stack 
       sw a1,4(sp)
      loop_exponnent:

      mv a3,s1       #a3=s1 (in the first time =a1)
      jal mymull   #s0=a1*s1   
      mv s1,s0      # s1=result 
      lw a1,4(sp)
      addi t0,t0,1 #mone++
      
      beq t0, t4, end_the_expo # If t0(mone of the loop) == (expo-1), then end the loop.
          
      j loop_exponnent
    # result (s1)*= a1
      
      
     end_the_expo:
     mv s0,s1
      lw ra,0(sp)
      addi sp sp,8
      ret
      
      ret_1 :
      li s0,1
      ret
      
     ret_0:
      li s0,0
      ret  
     
 mulling:
     jal ra, mymull
     j next
      
 mymull:
 
    # Russian Peasant Multiplication
    # Inputs:
    #   a1 = A (multiplicand)
    #   a3 = B (multiplier)
    # Output:
    #   s0 = result (A * B)

    addi sp,sp,-8 # save the return address
    sw ra,0(sp) 
    
    li s1,0              #result = 0
    xor t3, a1, a3      # t3 = a1 ^ a3 (check sign difference)
    slti t3, t3,0      # if t3 < 0, then A and B had different signs
      
    # Take absolute values of A and B
    bge a1, zero, abs_b   # if A >= 0, skip negation
   
    xori a1, a1, -1  
    addi a1, a1, 1  #a1=-a1
    
abs_b:
    bge a3, zero, loop    # if B >= 0, skip negation
    #  else = b<0
     xori a3, a3, -1  
    addi a3, a3, 1  #-a3=a3
 
 loop:
    andi t1, a3, 1        # Check if B is odd (B & 1)
    beq t1, zero, skip_add # If even, skip addition
      
    # result (s1)+= A:
   #keep the value a3 (b) in the stack 
    sw a3,4(sp)
    
    mv a3,s1       #a3=s1
    jal myadd      #s0=a1+s1   
    mv s1,s0      # s1=result 
    
    lw a3,4(sp)  #a3 (b)=the value he was befor the +
    #addi sp,sp,4

skip_add:
    slli a1, a1, 1        # A <<= 1 (Multiply A by 2)
    srli a3, a3, 1        # B >>= 1 (Divide B by 2)
    bne a3, zero, loop  #if b!=0 so keep going
end:
    beq t3, zero, done    
    xori s1,s1 , -1  
    addi s1, s1, 1  #s1=-s1
done:
   mv s0,s1
    # return result in s0
    lw ra,0(sp)
    addi sp,sp,8
     ret
    
     
 print_end:
   # output string result
     li a7,4
     la a0,result_text
     ecall
     
   #print the result that keeped in register s0
     li a7,1
     add a0,zero,s0
     ecall
     # end the program
     li a7, 10
     ecall 
 
.globl result
result:
     # output string result
     li a7,4
     la a0,result_text
     ecall
     
   #print the result that keeped in register t0
     li a7,1
     add a0,zero,s0
     ecall
     # start from the beginng
     j main
     
 .globl  print_error  
 print_error:
  # output string result
     li a7,4
     la a0,print_error_text
     ecall
     # start from the begining
     j main
 
  
 print_promopt:
    # keep the return addred in the stack
    addi sp,sp,-8
    sw ra 0(sp)
    li a7,4
    # print >>
    la t5, promot_text  
    mv a0,t5          
    ecall
    #get out the return addred from the stack
    lw ra 0(sp)
    addi sp,sp,8
    jalr zero, 0(ra)
   
    
 new_line:
    # keep the return addred in the stack
    addi sp,sp,-4
    sw ra 0(sp)
    # print new line \n
    li a7, 4  
    la a0, newline         
    ecall    
    #get out the return addred from the stack   
    lw ra 0(sp)
    addi sp,sp,4
    ret
    
main:
    # a1=first numper
    # a2= operator
    # a3=second number
    
    # print >>
    jal ra ,print_promopt 
    
    # input the number into a1
    li a0,0 
    li a7,5
    ecall
    mv a1,a0
    
    # new line \n
    jal ra ,new_line
    
    # print >>
    jal ra ,print_promopt 
    
   # input the operator into a2
    li a7, 12
    ecall
    mv a2, a0
     
     # new line \n
    jal ra ,new_line
    
     # print >>
    jal ra ,print_promopt 
    
    # input the next number into a3
    li a0,0 
    li a7,5
    ecall
    mv a3,a0
    
     # new line \n
    jal ra ,new_line
    
    # chek the operator in a2
    j check_operator
    
next:
     mv a1,s0
      # print >>
    jal ra ,print_promopt 
    
      # input the next operator into a2
    li a7, 12
    ecall
    mv a2, a0  
     
     li a4, '='    #special case
    beq a2,a4,result
    li a4, '@'    #special case
    beq a2,a4,print_end
    
  # print >>
    jal ra ,print_promopt 
    
     # input the next number into a3
    li a0,0 
    li a7,5
    ecall
    mv a3,a0
   
    # chek the operator
    j check_operator
    
   #exsmple;
   	#>> 3
	#>> >> +>> >> 2
	#>> >> =RESULT:  5
   
    
 
