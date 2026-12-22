# THE STARTER (src/starter): build\starter.exe - the museum's programs started by a small process the museum opens at
# its beginning, not by the museum (under Proton each start fork()ed the whole museum: a slow frame every time).
# A console program: the museum starts it with no window (src/museum/starter.gd).
if(WIN32)
  add_executable(starter src/starter/starter.cpp)
  target_link_libraries(starter PRIVATE shell32 ole32 setupapi)
endif()
