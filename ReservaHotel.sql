-- 1. Creación de la Base de Datos
CREATE DATABASE SistemaHotel;
USE SistemaHotel;

-- 2. Tabla de Tipos de Habitación
CREATE TABLE TiposHabitacion (
    TipoID INT IDENTITY(1,1) PRIMARY KEY,
    Nombre VARCHAR(50) NOT NULL, -- Individual, Doble, Suite, etc.
    Descripcion VARCHAR(250),
    PrecioPorNoche DECIMAL(10,2) NOT NULL CHECK (PrecioPorNoche > 0),
    CapacidadMaxima INT NOT NULL CHECK (CapacidadMaxima > 0)
);

-- 3. Tabla de Habitaciones
CREATE TABLE Habitaciones (
    HabitacionID INT IDENTITY(1,1) PRIMARY KEY,
    NumeroHabitacion VARCHAR(10) NOT NULL UNIQUE,
    TipoID INT NOT NULL,
    Estado VARCHAR(20) NOT NULL DEFAULT 'Disponible', -- Disponible, Ocupada, Mantenimiento, Limpieza
    Piso INT NOT NULL,
    FOREIGN KEY (TipoID) REFERENCES TiposHabitacion(TipoID)
);

-- 4. Tabla de Clientes (Huéspedes)
CREATE TABLE Clientes (
    ClienteID INT IDENTITY(1,1) PRIMARY KEY,
    Nombre VARCHAR(100) NOT NULL,
    Apellido VARCHAR(100) NOT NULL,
    DocumentoIdentidad VARCHAR(20) NOT NULL UNIQUE,
    Telefono VARCHAR(20),
    Email VARCHAR(100) UNIQUE,
    FechaRegistro DATETIME DEFAULT GETDATE()
);

-- 5. Tabla de Reservaciones
CREATE TABLE Reservaciones (
    ReservaID INT IDENTITY(1,1) PRIMARY KEY,
    ClienteID INT NOT NULL,
    HabitacionID INT NOT NULL,
    FechaCheckIn DATE NOT NULL,
    FechaCheckOut DATE NOT NULL,
    TotalPagar DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    EstadoReserva VARCHAR(20) NOT NULL DEFAULT 'Pendiente', -- Pendiente, Confirmada, Cancelada, Finalizada
    FechaCreacion DATETIME DEFAULT GETDATE(),
    CONSTRAINT FK_Reserva_Cliente FOREIGN KEY (ClienteID) REFERENCES Clientes(ClienteID),
    CONSTRAINT FK_Reserva_Habitacion FOREIGN KEY (HabitacionID) REFERENCES Habitaciones(HabitacionID),
    CONSTRAINT CK_Fechas CHECK (FechaCheckOut > FechaCheckIn)
);

-- 6. Tabla de Pagos
CREATE TABLE Pagos (
    PagoID INT IDENTITY(1,1) PRIMARY KEY,
    ReservaID INT NOT NULL,
    Monto DECIMAL(10,2) NOT NULL CHECK (Monto > 0),
    FechaPago DATETIME DEFAULT GETDATE(),
    MetodoPago VARCHAR(30) NOT NULL, -- Tarjeta, Efectivo, Transferencia
    FOREIGN KEY (ReservaID) REFERENCES Reservaciones(ReservaID)
);

-- Automatización y Lógica de Negocio (Stored Procedures & Triggers)
 CREATE PROCEDURE sp_RegistrarReserva
    @ClienteID INT,
    @HabitacionID INT,
    @FechaCheckIn DATE,
    @FechaCheckOut DATE
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @PrecioNoche DECIMAL(10,2);
    DECLARE @Dias INT;
    DECLARE @Total DECIMAL(10,2);

    -- Obtener el precio por noche de la habitación
    SELECT @PrecioNoche = th.PrecioPorNoche 
    FROM Habitaciones h
    INNER JOIN TiposHabitacion th ON h.TipoID = th.TipoID
    WHERE h.HabitacionID = @HabitacionID;

    -- Calcular cantidad de días de hospedaje
    SET @Dias = DATEDIFF(DAY, @FechaCheckIn, @FechaCheckOut);

    -- Calcular total
    SET @Total = @Dias * @PrecioNoche;

    -- Insertar reservación
    INSERT INTO Reservaciones (ClienteID, HabitacionID, FechaCheckIn, FechaCheckOut, TotalPagar, EstadoReserva)
    VALUES (@ClienteID, @HabitacionID, @FechaCheckIn, @FechaCheckOut, @Total, 'Confirmada');
    
    PRINT 'Reserva registrada exitosamente.';
END;

--Trigger para actualizar el estado de la habitación
CREATE TRIGGER tr_ActualizarEstadoHabitacion
ON Reservaciones
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Actualizar el estado de la habitación asociada a la reserva
    UPDATE Habitaciones
    SET Estado = 'Ocupada'
    FROM Habitaciones h
    INNER JOIN inserted i ON h.HabitacionID = i.HabitacionID
    WHERE i.EstadoReserva = 'Confirmada';
END;

--Consultas Analíticas del Negocio (DML)
SELECT h.NumeroHabitacion, th.Nombre AS Categoria, th.PrecioPorNoche, h.Piso
FROM Habitaciones h
INNER JOIN TiposHabitacion th ON h.TipoID = th.TipoID
WHERE h.Estado = 'Disponible';

--Reporte de Ocupación de Huéspedes Activos
SELECT r.ReservaID, CONCAT(c.Nombre, ' ', c.Apellido) AS Huésped, h.NumeroHabitacion, r.FechaCheckIn, r.FechaCheckOut
FROM Reservaciones r
INNER JOIN Clientes c ON r.ClienteID = c.ClienteID
INNER JOIN Habitaciones h ON r.HabitacionID = h.HabitacionID
WHERE r.EstadoReserva = 'Confirmada' AND CAST(GETDATE() AS DATE) BETWEEN r.FechaCheckIn AND r.FechaCheckOut;


