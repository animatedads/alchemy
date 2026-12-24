.section .rodata,"a",@progbits
.balign 16
.global full_image_start,full_image_end
full_image_start:
.incbin "evidence/dev14/rexx-r13938.img"
full_image_end:
.section .note.GNU-stack,"",@progbits
.section .rodata,"a",@progbits
.global json_start,json_end,logical_start,logical_end,regex_start,regex_end,json_suite_start,json_suite_end
json_start:
.incbin "personality/classes/json.cls"
json_end:
logical_start:
.incbin "personality/classes/logicalwrapper.cls"
logical_end:
regex_start:
.incbin "personality/classes/rxregexp.cls"
regex_end:
json_suite_start:
.incbin "personality/tests/test_json.rex"
json_suite_end:
.global constructs_start,constructs_end
constructs_start:
.incbin "personality/tests/test_all_constructs.json"
constructs_end:
