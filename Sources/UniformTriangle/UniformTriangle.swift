@preconcurrency import CGLAD
import CGLFW
import CGLLOADER

let framebufferSizeCallback: GLFWframebuffersizefun = { _, width, height in
  print("Resizing window to \(width)x\(height).")
  glViewport(0, 0, width, height)
}

func processInput(window: OpaquePointer!) {
  if glfwGetKey(window, GLFW_KEY_ESCAPE) == GLFW_PRESS {
    print("Closing window since user hit ESC.")
    glfwSetWindowShouldClose(window, GLFW_TRUE)
  }
}

let vertices: [Float] = [
  -0.5, -0.5, 0.0,
   0.5, -0.5, 0.0,
   0.0,  0.5, 0.0
]

let vertexShaderSource = """
#version 410 core
layout (location = 0) in vec3 aPos;

out vec4 vertexColor;

void main()
{
  gl_Position = vec4(aPos, 1.0);
}
"""

let fragmentShaderSource = """
#version 410 core
out vec4 FragColor;

uniform vec4 ourColor;

void main()
{
  FragColor = ourColor;
}
"""

@main
class UniformTriangle {
  static func main() {
    setupOpenGLContext()
    guard let window = glfwCreateWindow(800, 600, "Uniform Triangle", nil, nil) else {
      glfwTerminate()
      fatalError("Failed to create GLFW window.")
    }
    
    setupWindow(window: window)
    
    renderLoop(window: window)
    glfwTerminate()
  }
  
  static func setupOpenGLContext() {
    glfwInit()
    glfwWindowHint(GLFW_CONTEXT_VERSION_MAJOR, 3)
    glfwWindowHint(GLFW_CONTEXT_VERSION_MINOR, 3)
    glfwWindowHint(GLFW_OPENGL_PROFILE, GLFW_OPENGL_CORE_PROFILE)
    #if(os(macOS))
    glfwWindowHint(GLFW_OPENGL_FORWARD_COMPAT, GL_TRUE)
    #endif
  }
  
  static func setupWindow(window: OpaquePointer!) {
    glfwMakeContextCurrent(window)
    if gladLoadGLLoader(gladSwiftLoader) == 0 {
      fatalError("Failed to initialize GLAD")
    }
    glViewport(0, 0, 800, 600)
    glfwSetFramebufferSizeCallback(window, framebufferSizeCallback)
  }
  
  static func renderLoop(window: OpaquePointer!) {
    // MARK: Vertex Shader.
    let vertexShader: GLuint = glCreateShader(GLenum(GL_VERTEX_SHADER))
    vertexShaderSource.withCString { ptr in
      var cStringPtr: UnsafePointer<GLchar>? = UnsafePointer(ptr)
      glShaderSource(vertexShader, 1, &cStringPtr, nil)
    }
    glCompileShader(vertexShader)
    var status: GLint = 0
    glGetShaderiv(vertexShader, GLenum(GL_COMPILE_STATUS), &status)
    if status == GL_FALSE {
      var logLength: GLint = 0
      glGetShaderiv(vertexShader, GLenum(GL_INFO_LOG_LENGTH), &logLength)
      var log = [GLchar](repeating: 0, count: Int(logLength))
      glGetShaderInfoLog(vertexShader, logLength, nil, &log)
      print("Vertex shader compile error: \(String(cString: log))")
    }
    
    // MARK: Fragment Shader.
    let fragmentShader: GLuint = glCreateShader(GLenum(GL_FRAGMENT_SHADER))
    fragmentShaderSource.withCString { ptr in
      var cStringPtr: UnsafePointer<GLchar>? = UnsafePointer(ptr)
      glShaderSource(fragmentShader, 1, &cStringPtr, nil)
    }
    glCompileShader(fragmentShader)
    status = 0
    glGetShaderiv(fragmentShader, GLenum(GL_COMPILE_STATUS), &status)
    if status == GL_FALSE {
      var logLength: GLint = 0
      glGetShaderiv(fragmentShader, GLenum(GL_INFO_LOG_LENGTH), &logLength)
      var log = [GLchar](repeating: 0, count: Int(logLength))
      glGetShaderInfoLog(fragmentShader, logLength, nil, &log)
      print("Fragment shader compile error: \(String(cString: log))")
    }
    
    // MARK: Shader Program.
    let shaderProgram: GLuint = glCreateProgram()
    glAttachShader(shaderProgram, vertexShader)
    glAttachShader(shaderProgram, fragmentShader)
    glLinkProgram(shaderProgram)
    status = 0
    glGetProgramiv(shaderProgram, GLenum(GL_LINK_STATUS), &status)
    if status == GL_FALSE {
      var log = [GLchar](repeating: 0, count: Int(512))
      glGetProgramInfoLog(shaderProgram, 512, nil, &log)
      print("Shader program linking error: \(String(cString: log))")
    }
    glDeleteShader(vertexShader)
    glDeleteShader(fragmentShader)
    
    // MARK: VBO & VAO.
    var VBO: GLuint = 0
    var VAO: GLuint = 0
    glad_glGenVertexArrays(1, &VAO)
    glGenBuffers(1, &VBO)
    glad_glBindVertexArray(VAO)
    print("VBO: \(VBO), VAO: \(VAO)")
    glBindBuffer(GLenum(GL_ARRAY_BUFFER), VBO)
    glBufferData(
      GLenum(GL_ARRAY_BUFFER),
      vertices.count * MemoryLayout<Float>.stride,
      vertices,
      GLenum(GL_STATIC_DRAW)
    )
    glVertexAttribPointer(
      0,
      3,
      GLenum(GL_FLOAT),
      GLboolean(GLenum(GL_FALSE)),
      GLsizei(3 * MemoryLayout<Float>.stride),
      nil
    )
    glEnableVertexAttribArray(0)
    glBindBuffer(GLenum(GL_ARRAY_BUFFER), 0)
    while((glfwWindowShouldClose(window) == GLFW_FALSE)) {
      // Input.
      processInput(window: window)
      
      // Rendering commands here.
      // MARK: Background Clear.
      glClearColor(0.2, 0.3, 0.3, 1.0)
      glClear(GLbitfield(GL_COLOR_BUFFER_BIT))
      
      // MARK: Use Shader Program.
      let timeValue = glfwGetTime()
      let greenValue = (sin(timeValue) / 2.0) + 0.5
      let vertexColorLocation = glGetUniformLocation(shaderProgram, "ourColor")
      glUseProgram(shaderProgram)
      glUniform4f(vertexColorLocation, 0.0, GLfloat(greenValue), 0.0, 1.0)
      glad_glBindVertexArray(VAO)
      glDrawArrays(GLenum(GL_TRIANGLES), 0, 3)
      
      // Check and call events and swap the buffers.
      glfwSwapBuffers(window)
      glfwPollEvents()
    }
  }
}
