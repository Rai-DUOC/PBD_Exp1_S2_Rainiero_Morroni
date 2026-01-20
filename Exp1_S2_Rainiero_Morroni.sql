
/* -----------------------------------------------------------------------------
   ACTIVIDAD SUMATIVA 1 - Construyendo un Bloque PL/SQL Simple    
   ----------------------------------------------------------------------------- */
-- Activar salida de DBMS
SET SERVEROUTPUT ON

-- 1. Variable Bind para la fecha de proceso
VARIABLE b_fecha_proceso VARCHAR2(10);
EXEC :b_fecha_proceso := TO_CHAR(SYSDATE, 'DD/MM/YYYY');

-- DESC y SELECT para ver tablas relevantes para el caso:
-- DESC EMPLEADO;
-- SELECT * FROM EMPLEADO;
-- DESC ESTADO_CIVIL;
-- SELECT * FROM ESTADO_CIVIL;

-- 2. Limpieza de la tabla USUARIO_CLAVE antes de procesar
-- Debe iur fuera del bloque anonimo
TRUNCATE TABLE USUARIO_CLAVE;

DECLARE       
    -- Variables con formato de tabla de origen
    v_id_emp            EMPLEADO.ID_EMP%TYPE;
    v_numrun            EMPLEADO.NUMRUN_EMP%TYPE;
    v_dvrun             EMPLEADO.DVRUN_EMP%TYPE;
    v_pnombre           EMPLEADO.PNOMBRE_EMP%TYPE;
    v_appaterno         EMPLEADO.APPATERNO_EMP%TYPE;
    v_apmaterno         EMPLEADO.APMATERNO_EMP%TYPE;
    v_sueldo            EMPLEADO.SUELDO_BASE%TYPE;
    v_fecha_nac         EMPLEADO.FECHA_NAC%TYPE;
    v_fecha_contrato    EMPLEADO.FECHA_CONTRATO%TYPE;
    v_nombre_est_civil  ESTADO_CIVIL.NOMBRE_ESTADO_CIVIL%TYPE;
    
    -- Variables para el caso
    v_nombre_completo   USUARIO_CLAVE.NOMBRE_EMPLEADO%TYPE;
    v_fecha_proc_date   DATE;
    v_contador_proc     NUMBER := 0;    -- Contador de empleados procesados
    v_total_empleados   NUMBER;         -- Para el total de empleados y controlar transacciones
    
    -- Variables para crear el USUARIO
    v_usu_letra_ec      VARCHAR2(1);
    v_usu_tres_nom      VARCHAR2(3);
    v_usu_largo_nom     NUMBER;
    v_usu_ult_sueldo    VARCHAR2(1);
    v_usu_annos_antig   NUMBER;
    v_usu_marca_x       VARCHAR2(1);
    v_usuario_final     USUARIO_CLAVE.NOMBRE_USUARIO%TYPE;

    -- Variables para crear la CLAVE
    v_pass_tercer_run   VARCHAR2(1);
    v_pass_annio_nac    NUMBER;
    v_pass_tres_sueldo  VARCHAR2(3);
    v_pass_letras_ape   VARCHAR2(2);
    v_pass_fecha_bd     VARCHAR2(6);
    v_clave_final       USUARIO_CLAVE.CLAVE_USUARIO%TYPE;

BEGIN
    -- Convertir fecha de bind a DATE para calculos
    v_fecha_proc_date := TO_DATE(:b_fecha_proceso, 'DD/MM/YYYY');

    -- Variable v_total_empleados de la tabla EMPLEADO.
    SELECT COUNT(*) INTO v_total_empleados FROM EMPLEADO;
    
    
    -- 3. CICLO FOR para recorrer empleados desde el 100 al 320
    FOR i IN 100 .. 320 LOOP
        
        BEGIN
            SELECT e.id_emp, e.numrun_emp, e.dvrun_emp, e.pnombre_emp, e.appaterno_emp, e.apmaterno_emp,
                   e.sueldo_base, e.fecha_nac, e.fecha_contrato, ec.nombre_estado_civil
              INTO v_id_emp, v_numrun, v_dvrun, v_pnombre, v_appaterno, v_apmaterno,
                   v_sueldo, v_fecha_nac, v_fecha_contrato, v_nombre_est_civil
              FROM EMPLEADO e
              -- JOIN tabla EMPLEADO con ESTADO CIVIL
              JOIN ESTADO_CIVIL ec ON e.id_estado_civil = ec.id_estado_civil
             WHERE e.id_emp = i;
             
            -- Obtener Nombre Completo
            v_nombre_completo := v_pnombre || ' ' || v_appaterno || ' ' || v_apmaterno;

            /*
            * I. CREACION DE NOMBRE DE USUARIO
            */
            -- a. Primera letra estado civil en minuscula
            v_usu_letra_ec := SUBSTR(LOWER(v_nombre_est_civil), 1, 1);
            
            -- b. Tres primeras letras del primer nombre (En mayusculas segun Figura 1)
            v_usu_tres_nom := SUBSTR(UPPER(v_pnombre), 1, 3);
            
            -- c. Largo del primer nombre
            v_usu_largo_nom := LENGTH(v_pnombre);
            
            -- d. Un ASTERISCO (Se agrega a la concatenacion)
            
            -- e. Ultimo dígito sueldo base
            v_usu_ult_sueldo := SUBSTR(TO_CHAR(v_sueldo), -1);
            
            -- f. Digito verificador del run del empleado (v_dvrun se agrega a la concatenacion)
            
            -- g. Años trabajados redondeado
            v_usu_annos_antig := ROUND(MONTHS_BETWEEN(v_fecha_proc_date, v_fecha_contrato) / 12);
            
            --h. Regla: Adicionar una X al final si v_usu_annos_antig es menor a 10
            IF v_usu_annos_antig < 10 THEN
                v_usu_marca_x := 'X';
            ELSE
                v_usu_marca_x := '';
            END IF;

            -- === Concatenacion final para generar el USUARIO: ===
            v_usuario_final := v_usu_letra_ec || v_usu_tres_nom || v_usu_largo_nom || '*' ||
                               v_usu_ult_sueldo || v_dvrun || v_usu_annos_antig || v_usu_marca_x;

            /*
            * II. CREACION DE CLAVE DE USUARIO
            */
            -- a. Tercer digito del RUN
            v_pass_tercer_run := SUBSTR(TO_CHAR(v_numrun), 3, 1);
            
            -- b. Año nacimiento + 2
            v_pass_annio_nac := TO_NUMBER(TO_CHAR(v_fecha_nac, 'YYYY')) + 2;
            
            -- c. Tres ultimos digitos sueldo base - 1
            v_pass_tres_sueldo := SUBSTR(TO_CHAR(v_sueldo - 1), -3);
            
            -- d. Letras del apellido segun ESTADO CIVIL en minuscular (Uso bloque ELSIF ya que las condiciones son > 2)
            IF v_nombre_est_civil IN ('CASADO', 'ACUERDO DE UNION CIVIL') THEN
                -- Dos primeras letras
                v_pass_letras_ape := SUBSTR(LOWER(v_appaterno), 1, 2);
                
            ELSIF v_nombre_est_civil IN ('DIVORCIADO', 'SOLTERO') THEN
                -- Primera y ultima letra
                v_pass_letras_ape := SUBSTR(LOWER(v_appaterno), 1, 1) || SUBSTR(LOWER(v_appaterno), -1);
                
            ELSIF v_nombre_est_civil = 'VIUDO' THEN
                -- Antepenultima y penultima                
                v_pass_letras_ape := SUBSTR(LOWER(v_appaterno), -3, 2); -- -3 para empezar 3 caracteres antes del final, largo 2.
                
            ELSIF v_nombre_est_civil = 'SEPARADO' THEN
                -- Dos ultimas letras
                v_pass_letras_ape := SUBSTR(LOWER(v_appaterno), -2);
            
            END IF;
            
            -- e. ID del empleado v_id_emp (Se agrega a concatenacion)
            
            -- f. Mes y año (En numeros MMYYYY segun Figura 1)
            v_pass_fecha_bd := TO_CHAR(v_fecha_proc_date, 'MMYYYY');

            -- === Concatenacion final para crear la CLAVE: ===
            v_clave_final := v_pass_tercer_run || v_pass_annio_nac || v_pass_tres_sueldo || 
                             v_pass_letras_ape || v_id_emp || v_pass_fecha_bd;

            

            -- 4. Insercion de resultados en tabla USUARIO_CLAVE
            INSERT INTO USUARIO_CLAVE (id_emp, numrun_emp, dvrun_emp, nombre_empleado, nombre_usuario, clave_usuario)
            VALUES (v_id_emp, v_numrun, v_dvrun, v_nombre_completo, v_usuario_final, v_clave_final);

            -- Incrementar contador
            v_contador_proc := v_contador_proc + 1;

        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                -- Si el ID del loop no existe en la tabla EMPLEADO, no hace nada y continua
                NULL;
            WHEN OTHERS THEN
                DBMS_OUTPUT.PUT_LINE('Error procesando empleado ID ' || i || '.');
        END;
        
    END LOOP;

    -- 5. Confirmar transacciones
    IF v_contador_proc = v_total_empleados THEN
        COMMIT;
        DBMS_OUTPUT.PUT_LINE('Proceso finalizado exitosamente.');
        DBMS_OUTPUT.PUT_LINE('Total empleados procesados: ' || v_contador_proc);
    ELSE
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('Error: Se procesaron ' || v_contador_proc || ' de ' || v_total_empleados || ' empleados. Se realiza ROLLBACK');
    END IF;
               
    
END;
/

-- CONSULTA PARA VER LOS RESULTADOS INSERTADOS EN TABLA USUARIO_CLAVE
SELECT * FROM USUARIO_CLAVE ORDER BY ID_EMP ASC;

