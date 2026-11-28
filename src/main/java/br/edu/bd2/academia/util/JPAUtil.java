package br.edu.bd2.academia.util;

import javax.persistence.EntityManager;

import javax.persistence.EntityManagerFactory;

import javax.persistence.Persistence;

/** Reutiliza a fábrica para evitar reinicializar o mapeamento e o pool a cada unidade de trabalho. */
public final class JPAUtil {

    private static final EntityManagerFactory EMF = Persistence.createEntityManagerFactory("academiaPU");
    private JPAUtil() { }
    public static EntityManager getEntityManager() {
        return EMF.createEntityManager();
    }

    public static void fechar() {
        if (EMF.isOpen()) {
            EMF.close();
        }
    }
}
