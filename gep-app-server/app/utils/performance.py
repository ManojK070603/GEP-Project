import time
import functools
from flask import current_app, g
from typing import Callable, Any

def performance_monitor(operation_name: str = None):
    """Decorator to monitor function performance."""
    def decorator(func: Callable) -> Callable:
        @functools.wraps(func)
        def wrapper(*args, **kwargs) -> Any:
            start_time = time.perf_counter()
            operation = operation_name or f"{func.__module__}.{func.__name__}"
            
            # Log start
            current_app.logger.info(f"Started {operation}")
            
            try:
                result = func(*args, **kwargs)
                duration = (time.perf_counter() - start_time) * 1000  # Convert to ms
                
                # Log completion
                current_app.logger.info(f"Completed {operation} in {duration:.2f}ms")
                
                # Store timing in request context for debugging
                if not hasattr(g, 'performance_metrics'):
                    g.performance_metrics = []
                g.performance_metrics.append({
                    'operation': operation,
                    'duration_ms': duration,
                    'status': 'success'
                })
                
                # Warn on slow operations
                if duration > 1000:  # > 1 second
                    current_app.logger.warning(f"Slow operation: {operation} took {duration:.2f}ms")
                
                return result
                
            except Exception as e:
                duration = (time.perf_counter() - start_time) * 1000
                current_app.logger.error(f"Failed {operation} after {duration:.2f}ms: {str(e)}")
                
                if not hasattr(g, 'performance_metrics'):
                    g.performance_metrics = []
                g.performance_metrics.append({
                    'operation': operation,
                    'duration_ms': duration,
                    'status': 'error',
                    'error': str(e)
                })
                
                raise
                
        return wrapper
    return decorator

def db_query_monitor(query_name: str = None):
    """Decorator specifically for database queries."""
    def decorator(func: Callable) -> Callable:
        @functools.wraps(func)
        def wrapper(*args, **kwargs) -> Any:
            start_time = time.perf_counter()
            query = query_name or f"DB_{func.__name__}"
            
            current_app.logger.debug(f"Query {query} started")
            
            try:
                result = func(*args, **kwargs)
                duration = (time.perf_counter() - start_time) * 1000
                
                current_app.logger.debug(f"Query {query}: {duration:.2f}ms")
                
                # Warn on slow queries
                if duration > 500:  # > 500ms
                    current_app.logger.warning(f"Slow query: {query} took {duration:.2f}ms")
                
                return result
                
            except Exception as e:
                duration = (time.perf_counter() - start_time) * 1000
                current_app.logger.error(f"Query {query} failed after {duration:.2f}ms: {str(e)}")
                raise
                
        return wrapper
    return decorator